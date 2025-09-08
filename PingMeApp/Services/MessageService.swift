import Foundation

// MARK: - Message Service
class MessageService: ObservableObject {
    static let shared = MessageService()
    
    private let apiClient = APIClient.shared
    
    private init() {}
    
    // MARK: - Get Messages for Conversation
    func getMessages(for conversationId: UUID, limit: Int = AppConfig.messagePageSize, offset: Int = 0) async throws -> [Message] {
        var endpoint = AppConfig.Endpoints.conversationMessages(conversationId: conversationId)
        
        // Add pagination parameters
        var urlComponents = URLComponents(string: endpoint)
        urlComponents?.queryItems = [
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset))
        ]
        
        if let urlString = urlComponents?.url?.path {
            endpoint = urlString
        }
        
        let messages: [Message] = try await apiClient.request(
            endpoint: endpoint,
            method: .GET,
            responseType: [Message].self,
            requiresAuth: true
        )
        
        // Sort messages by creation date (oldest first for chat display)
        return messages.sorted { $0.createdAt < $1.createdAt }
    }
    
    // MARK: - Send Message
    func sendMessage(to conversationId: UUID, content: String) async throws -> Message {
        let request = SendMessageRequest(content: content)
        
        let message: Message = try await apiClient.request(
            endpoint: AppConfig.Endpoints.sendMessage(conversationId: conversationId),
            method: .POST,
            body: request,
            responseType: Message.self,
            requiresAuth: true
        )
        
        return message
    }
    
    // MARK: - Get Message by ID
    func getMessage(id: UUID) async throws -> Message {
        let message: Message = try await apiClient.request(
            endpoint: "\(AppConfig.Endpoints.messages)/\(id.uuidString)",
            method: .GET,
            responseType: Message.self,
            requiresAuth: true
        )
        
        return message
    }
    
    // MARK: - Edit Message
    func editMessage(id: UUID, newContent: String) async throws -> Message {
        struct EditMessageRequest: Codable {
            let content: String
        }
        
        let request = EditMessageRequest(content: newContent)
        
        let message: Message = try await apiClient.request(
            endpoint: "\(AppConfig.Endpoints.messages)/\(id.uuidString)",
            method: .PATCH,
            body: request,
            responseType: Message.self,
            requiresAuth: true
        )
        
        return message
    }
    
    // MARK: - Delete Message
    func deleteMessage(id: UUID) async throws {
        try await apiClient.requestNoResponse(
            endpoint: "\(AppConfig.Endpoints.messages)/\(id.uuidString)",
            method: .DELETE,
            requiresAuth: true
        )
    }
    
    // MARK: - Search Messages in Conversation
    func searchMessages(in conversationId: UUID, query: String) async throws -> [Message] {
        var endpoint = AppConfig.Endpoints.conversationMessages(conversationId: conversationId)
        
        var urlComponents = URLComponents(string: endpoint)
        urlComponents?.queryItems = [
            URLQueryItem(name: "search", value: query)
        ]
        
        if let urlString = urlComponents?.url?.path {
            endpoint = urlString
        }
        
        let messages: [Message] = try await apiClient.request(
            endpoint: endpoint,
            method: .GET,
            responseType: [Message].self,
            requiresAuth: true
        )
        
        return messages.sorted { $0.createdAt < $1.createdAt }
    }
    
    // MARK: - Mark Messages as Read
    func markMessagesAsRead(conversationId: UUID, messageIds: [UUID]) async throws {
        struct MarkAsReadRequest: Codable {
            let messageIds: [UUID]
            
            enum CodingKeys: String, CodingKey {
                case messageIds = "message_ids"
            }
        }
        
        let request = MarkAsReadRequest(messageIds: messageIds)
        
        try await apiClient.requestNoResponse(
            endpoint: "\(AppConfig.Endpoints.conversations)/\(conversationId.uuidString)/read",
            method: .POST,
            body: request,
            requiresAuth: true
        )
    }
    
    // MARK: - Get Message History (Pagination)
    func getMessageHistory(
        for conversationId: UUID,
        before messageId: UUID? = nil,
        limit: Int = AppConfig.messagePageSize
    ) async throws -> [Message] {
        var endpoint = AppConfig.Endpoints.conversationMessages(conversationId: conversationId)
        
        var queryItems = [URLQueryItem(name: "limit", value: String(limit))]
        
        if let messageId = messageId {
            queryItems.append(URLQueryItem(name: "before", value: messageId.uuidString))
        }
        
        var urlComponents = URLComponents(string: endpoint)
        urlComponents?.queryItems = queryItems
        
        if let urlString = urlComponents?.url?.path {
            endpoint = urlString
        }
        
        let messages: [Message] = try await apiClient.request(
            endpoint: endpoint,
            method: .GET,
            responseType: [Message].self,
            requiresAuth: true
        )
        
        return messages.sorted { $0.createdAt < $1.createdAt }
    }
}

// MARK: - Message Validation
extension MessageService {
    
    // MARK: - Validate Message Content
    static func isValidMessageContent(_ content: String) -> (isValid: Bool, errorMessage: String?) {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmedContent.isEmpty {
            return (false, "Message cannot be empty")
        }
        
        if trimmedContent.count > AppConfig.maxMessageLength {
            return (false, "Message is too long (max \(AppConfig.maxMessageLength) characters)")
        }
        
        return (true, nil)
    }
    
    // MARK: - Sanitize Message Content
    static func sanitizeMessageContent(_ content: String) -> String {
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Message Helpers
extension MessageService {
    
    // MARK: - Check if Message is from Current User
    func isMessageFromCurrentUser(_ message: Message) -> Bool {
        guard let currentUser = KeychainHelper.loadCurrentUser() else {
            return false
        }
        return message.sender.id == currentUser.id
    }
    
    // MARK: - Group Messages by Date
    func groupMessagesByDate(_ messages: [Message]) -> [(date: Date, messages: [Message])] {
        let calendar = Calendar.current
        let groupedDict = Dictionary(grouping: messages) { message in
            calendar.startOfDay(for: message.createdAt)
        }
        
        return groupedDict.map { (date: $0.key, messages: $0.value.sorted { $0.createdAt < $1.createdAt }) }
            .sorted { $0.date < $1.date }
    }
    
    // MARK: - Format Message Time
    func formatMessageTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    // MARK: - Format Message Date
    func formatMessageDate(_ date: Date) -> String {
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
}
