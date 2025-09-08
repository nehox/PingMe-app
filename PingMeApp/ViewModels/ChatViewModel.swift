import Foundation
import SwiftUI
import Combine

// MARK: - Chat View Model
@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var conversation: Conversation?
    @Published var messageText = ""
    @Published var isLoading = false
    @Published var isSendingMessage = false
    @Published var isLoadingMoreMessages = false
    @Published var canLoadMoreMessages = true
    @Published var isTyping = false
    @Published var typingUsers: [User] = []
    @Published var connectionStatus: WebSocketService.ConnectionStatus = .disconnected
    @Published var errorHandler = ErrorHandler()
    
    private let messageService = MessageService.shared
    private let webSocketService = WebSocketService.shared
    private let authService = AuthService.shared
    private var conversationId: UUID?
    private var typingTimer: Timer?
    private var cancellables = Set<AnyCancellable>()
    
    private let messagePageSize = AppConfig.messagePageSize
    
    init() {
        setupWebSocketObservers()
    }
    
    deinit {
        disconnect()
        typingTimer?.invalidate()
    }
    
    // MARK: - Setup
    func setup(conversation: Conversation) {
        self.conversation = conversation
        self.conversationId = conversation.id
        
        loadMessages()
        connectToWebSocket()
    }
    
    // MARK: - WebSocket Setup
    private func setupWebSocketObservers() {
        // Observe connection status
        webSocketService.$connectionStatus
            .receive(on: DispatchQueue.main)
            .assign(to: &$connectionStatus)
        
        // Set up message handlers
        webSocketService.onMessageReceived = { [weak self] message in
            DispatchQueue.main.async {
                self?.handleReceivedMessage(message)
            }
        }
        
        webSocketService.onUserJoined = { [weak self] user in
            DispatchQueue.main.async {
                self?.handleUserJoined(user)
            }
        }
        
        webSocketService.onUserLeft = { [weak self] user in
            DispatchQueue.main.async {
                self?.handleUserLeft(user)
            }
        }
        
        webSocketService.onError = { [weak self] error in
            DispatchQueue.main.async {
                self?.errorHandler.handle(error)
            }
        }
    }
    
    // MARK: - Load Messages
    func loadMessages() async {
        guard let conversationId = conversationId, !isLoading else { return }
        
        isLoading = true
        
        do {
            let fetchedMessages = try await messageService.getMessages(
                for: conversationId,
                limit: messagePageSize
            )
            messages = fetchedMessages
            canLoadMoreMessages = fetchedMessages.count >= messagePageSize
            
            if AppConfig.isDebugMode {
                print("✅ Loaded \(fetchedMessages.count) messages for conversation")
            }
        } catch {
            errorHandler.handle(error)
        }
        
        isLoading = false
    }
    
    // MARK: - Load More Messages
    func loadMoreMessages() async {
        guard let conversationId = conversationId,
              !isLoadingMoreMessages,
              canLoadMoreMessages,
              !messages.isEmpty else { return }
        
        isLoadingMoreMessages = true
        
        do {
            let oldestMessage = messages.first
            let olderMessages = try await messageService.getMessageHistory(
                for: conversationId,
                before: oldestMessage?.id,
                limit: messagePageSize
            )
            
            if !olderMessages.isEmpty {
                messages.insert(contentsOf: olderMessages, at: 0)
                canLoadMoreMessages = olderMessages.count >= messagePageSize
            } else {
                canLoadMoreMessages = false
            }
            
            if AppConfig.isDebugMode {
                print("✅ Loaded \(olderMessages.count) more messages")
            }
        } catch {
            errorHandler.handle(error)
        }
        
        isLoadingMoreMessages = false
    }
    
    // MARK: - Send Message
    func sendMessage() async {
        guard let conversationId = conversationId,
              !isSendingMessage,
              !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        
        let content = MessageService.sanitizeMessageContent(messageText)
        
        // Validate message content
        let validation = MessageService.isValidMessageContent(content)
        guard validation.isValid else {
            errorHandler.handle(AppError.validationError(validation.errorMessage ?? "Invalid message"))
            return
        }
        
        isSendingMessage = true
        let tempText = messageText
        messageText = "" // Clear input immediately for better UX
        
        do {
            let sentMessage = try await messageService.sendMessage(
                to: conversationId,
                content: content
            )
            
            // Add message to local list if not already added via WebSocket
            if !messages.contains(where: { $0.id == sentMessage.id }) {
                messages.append(sentMessage)
            }
            
            // Stop typing indicator
            stopTyping()
            
            if AppConfig.isDebugMode {
                print("✅ Message sent successfully")
            }
        } catch {
            // Restore message text on error
            messageText = tempText
            errorHandler.handle(error)
        }
        
        isSendingMessage = false
    }
    
    // MARK: - WebSocket Connection
    private func connectToWebSocket() {
        guard let conversationId = conversationId else { return }
        webSocketService.connect(to: conversationId)
    }
    
    func disconnect() {
        webSocketService.disconnect()
    }
    
    // MARK: - Message Handlers
    private func handleReceivedMessage(_ message: Message) {
        // Only add message if it's not already in the list
        if !messages.contains(where: { $0.id == message.id }) {
            messages.append(message)
            
            if AppConfig.isDebugMode {
                print("📨 Received new message from \(message.sender.username)")
            }
        }
    }
    
    private func handleUserJoined(_ user: User) {
        if AppConfig.isDebugMode {
            print("👋 User joined: \(user.username)")
        }
    }
    
    private func handleUserLeft(_ user: User) {
        if AppConfig.isDebugMode {
            print("👋 User left: \(user.username)")
        }
    }
    
    // MARK: - Typing Indicators
    func startTyping() {
        guard !isTyping else { return }
        
        isTyping = true
        webSocketService.sendTypingIndicator(isTyping: true)
        
        // Reset typing timer
        typingTimer?.invalidate()
        typingTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
            self?.stopTyping()
        }
    }
    
    func stopTyping() {
        guard isTyping else { return }
        
        isTyping = false
        webSocketService.sendTypingIndicator(isTyping: false)
        typingTimer?.invalidate()
        typingTimer = nil
    }
    
    func onMessageTextChanged() {
        if !messageText.isEmpty && !isTyping {
            startTyping()
        } else if messageText.isEmpty && isTyping {
            stopTyping()
        } else if !messageText.isEmpty && isTyping {
            // Reset typing timer
            typingTimer?.invalidate()
            typingTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { [weak self] _ in
                self?.stopTyping()
            }
        }
    }
    
    // MARK: - Message Utilities
    func isMessageFromCurrentUser(_ message: Message) -> Bool {
        guard let currentUser = authService.getStoredUser() else { return false }
        return message.sender.id == currentUser.id
    }
    
    func shouldShowDateSeparator(for message: Message, at index: Int) -> Bool {
        guard index > 0 else { return true }
        
        let previousMessage = messages[index - 1]
        let calendar = Calendar.current
        
        return !calendar.isDate(message.createdAt, inSameDayAs: previousMessage.createdAt)
    }
    
    func shouldShowSenderName(for message: Message, at index: Int) -> Bool {
        // Always show sender name for group conversations
        guard let conversation = conversation, conversation.participants.count > 2 else {
            return false
        }
        
        // Don't show for current user's messages
        if isMessageFromCurrentUser(message) {
            return false
        }
        
        // Show if this is the first message or if sender changed
        guard index > 0 else { return true }
        
        let previousMessage = messages[index - 1]
        return message.sender.id != previousMessage.sender.id
    }
    
    func formatMessageTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    func formatDateSeparator(_ date: Date) -> String {
        let calendar = Calendar.current
        let now = Date()
        
        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else if calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear) {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE"
            return formatter.string(from: date)
        } else {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            return formatter.string(from: date)
        }
    }
    
    // MARK: - Message Actions
    func deleteMessage(_ message: Message) async {
        guard isMessageFromCurrentUser(message) else { return }
        
        do {
            try await messageService.deleteMessage(id: message.id)
            messages.removeAll { $0.id == message.id }
            
            if AppConfig.isDebugMode {
                print("✅ Message deleted successfully")
            }
        } catch {
            errorHandler.handle(error)
        }
    }
    
    func editMessage(_ message: Message, newContent: String) async {
        guard isMessageFromCurrentUser(message) else { return }
        
        let content = MessageService.sanitizeMessageContent(newContent)
        let validation = MessageService.isValidMessageContent(content)
        
        guard validation.isValid else {
            errorHandler.handle(AppError.validationError(validation.errorMessage ?? "Invalid message"))
            return
        }
        
        do {
            let updatedMessage = try await messageService.editMessage(id: message.id, newContent: content)
            
            if let index = messages.firstIndex(where: { $0.id == message.id }) {
                messages[index] = updatedMessage
            }
            
            if AppConfig.isDebugMode {
                print("✅ Message edited successfully")
            }
        } catch {
            errorHandler.handle(error)
        }
    }
}

// MARK: - Chat State
extension ChatViewModel {
    var hasMessages: Bool {
        return !messages.isEmpty
    }
    
    var canSendMessage: Bool {
        return !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && 
               !isSendingMessage &&
               webSocketService.canSendMessages
    }
    
    var conversationTitle: String {
        guard let conversation = conversation else { return "Chat" }
        
        if let title = conversation.title, !title.isEmpty {
            return title
        }
        
        // Filter out current user for display
        guard let currentUser = authService.getStoredUser() else {
            return conversation.displayTitle
        }
        
        let otherParticipants = conversation.participants.filter { $0.id != currentUser.id }
        
        if otherParticipants.isEmpty {
            return "You"
        }
        
        return otherParticipants.map { $0.username }.joined(separator: ", ")
    }
    
    var connectionStatusText: String {
        return webSocketService.connectionStatusText
    }
}
