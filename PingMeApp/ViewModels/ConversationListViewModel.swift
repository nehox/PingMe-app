import Foundation
import SwiftUI

// MARK: - Conversation List View Model
@MainActor
class ConversationListViewModel: ObservableObject {
    @Published var conversations: [Conversation] = []
    @Published var isLoading = false
    @Published var isRefreshing = false
    @Published var searchText = ""
    @Published var filteredConversations: [Conversation] = []
    @Published var showingNewConversation = false
    @Published var availableUsers: [User] = []
    @Published var errorHandler = ErrorHandler()
    
    private let conversationService = ConversationService.shared
    private let authService = AuthService.shared
    
    init() {
        loadConversations()
    }
    
    // MARK: - Load Conversations
    func loadConversations() async {
        guard !isLoading else { return }
        
        isLoading = true
        
        do {
            let fetchedConversations = try await conversationService.getConversations()
            conversations = fetchedConversations
            updateFilteredConversations()
            
            if AppConfig.isDebugMode {
                print("✅ Loaded \(fetchedConversations.count) conversations")
            }
        } catch {
            errorHandler.handle(error)
        }
        
        isLoading = false
    }
    
    // MARK: - Refresh Conversations
    func refreshConversations() async {
        guard !isRefreshing else { return }
        
        isRefreshing = true
        
        do {
            let fetchedConversations = try await conversationService.getConversations()
            conversations = fetchedConversations
            updateFilteredConversations()
        } catch {
            errorHandler.handle(error)
        }
        
        isRefreshing = false
    }
    
    // MARK: - Load Available Users
    func loadAvailableUsers() async {
        do {
            availableUsers = try await conversationService.getAvailableUsers()
        } catch {
            errorHandler.handle(error)
        }
    }
    
    // MARK: - Search Conversations
    func updateFilteredConversations() {
        if searchText.isEmpty {
            filteredConversations = conversations
        } else {
            filteredConversations = conversations.filter { conversation in
                // Search in conversation title
                if let title = conversation.title?.lowercased(),
                   title.contains(searchText.lowercased()) {
                    return true
                }
                
                // Search in participant names
                let participantNames = conversation.participants.map { $0.username.lowercased() }
                for name in participantNames {
                    if name.contains(searchText.lowercased()) {
                        return true
                    }
                }
                
                // Search in last message content
                if let lastMessage = conversation.lastMessage?.content.lowercased(),
                   lastMessage.contains(searchText.lowercased()) {
                    return true
                }
                
                return false
            }
        }
    }
    
    // MARK: - Create New Conversation
    func createConversation(with user: User, title: String? = nil) async -> Conversation? {
        do {
            // Check if conversation already exists
            let existingConversation = try await conversationService.findExistingConversationWithUser(userId: user.id)
            
            if let existing = existingConversation {
                return existing
            }
            
            // Create new conversation
            let newConversation = try await conversationService.createConversationWithUser(
                userId: user.id,
                title: title
            )
            
            // Add to local list
            conversations.insert(newConversation, at: 0)
            updateFilteredConversations()
            
            if AppConfig.isDebugMode {
                print("✅ Created new conversation with \(user.username)")
            }
            
            return newConversation
        } catch {
            errorHandler.handle(error)
            return nil
        }
    }
    
    // MARK: - Create Group Conversation
    func createGroupConversation(with users: [User], title: String) async -> Conversation? {
        guard !users.isEmpty else { return nil }
        
        do {
            let userIds = users.map { $0.id }
            let newConversation = try await conversationService.createConversation(
                title: title,
                participantIds: userIds
            )
            
            // Add to local list
            conversations.insert(newConversation, at: 0)
            updateFilteredConversations()
            
            if AppConfig.isDebugMode {
                print("✅ Created new group conversation: \(title)")
            }
            
            return newConversation
        } catch {
            errorHandler.handle(error)
            return nil
        }
    }
    
    // MARK: - Delete Conversation
    func deleteConversation(_ conversation: Conversation) async {
        do {
            try await conversationService.leaveConversation(conversationId: conversation.id)
            
            // Remove from local list
            conversations.removeAll { $0.id == conversation.id }
            updateFilteredConversations()
            
            if AppConfig.isDebugMode {
                print("✅ Left conversation: \(conversation.displayTitle)")
            }
        } catch {
            errorHandler.handle(error)
        }
    }
    
    // MARK: - Update Conversation
    func updateConversation(_ updatedConversation: Conversation) {
        if let index = conversations.firstIndex(where: { $0.id == updatedConversation.id }) {
            conversations[index] = updatedConversation
            updateFilteredConversations()
        }
    }
    
    // MARK: - Mark Conversation as Updated
    func markConversationAsUpdated(_ conversationId: UUID, with message: Message) {
        guard let index = conversations.firstIndex(where: { $0.id == conversationId }) else {
            return
        }
        
        var updatedConversation = conversations[index]
        
        // Create a new conversation with updated last message and timestamp
        let newConversation = Conversation(
            id: updatedConversation.id,
            title: updatedConversation.title,
            participants: updatedConversation.participants,
            lastMessage: message,
            createdAt: updatedConversation.createdAt,
            updatedAt: message.createdAt
        )
        
        conversations[index] = newConversation
        
        // Sort conversations by updated date
        conversations.sort { $0.updatedAt > $1.updatedAt }
        updateFilteredConversations()
    }
    
    // MARK: - Get Conversation Display Info
    func getConversationDisplayTitle(_ conversation: Conversation) -> String {
        if let title = conversation.title, !title.isEmpty {
            return title
        }
        
        // Filter out current user from participants for display
        guard let currentUser = authService.getStoredUser() else {
            return conversation.displayTitle
        }
        
        let otherParticipants = conversation.participants.filter { $0.id != currentUser.id }
        
        if otherParticipants.isEmpty {
            return "You"
        }
        
        return otherParticipants.map { $0.username }.joined(separator: ", ")
    }
    
    func getConversationDisplaySubtitle(_ conversation: Conversation) -> String {
        guard let lastMessage = conversation.lastMessage else {
            return "No messages yet"
        }
        
        let senderPrefix = isMessageFromCurrentUser(lastMessage) ? "You: " : "\(lastMessage.sender.username): "
        return senderPrefix + lastMessage.content
    }
    
    private func isMessageFromCurrentUser(_ message: Message) -> Bool {
        guard let currentUser = authService.getStoredUser() else { return false }
        return message.sender.id == currentUser.id
    }
}

// MARK: - Search Functionality
extension ConversationListViewModel {
    func performSearch() async {
        guard !searchText.isEmpty else {
            updateFilteredConversations()
            return
        }
        
        do {
            let searchResults = try await conversationService.searchConversations(query: searchText)
            filteredConversations = searchResults
        } catch {
            errorHandler.handle(error)
            // Fallback to local search
            updateFilteredConversations()
        }
    }
}

// MARK: - Conversation State
extension ConversationListViewModel {
    var hasConversations: Bool {
        return !conversations.isEmpty
    }
    
    var displayedConversations: [Conversation] {
        return searchText.isEmpty ? conversations : filteredConversations
    }
    
    var isSearching: Bool {
        return !searchText.isEmpty
    }
}
