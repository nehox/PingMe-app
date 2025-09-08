import Foundation

// MARK: - Message Model
struct Message: Codable, Identifiable, Equatable {
    let id: UUID
    let content: String
    let sender: User
    let conversationId: UUID
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case content
        case sender
        case conversationId = "conversation_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
    
    var isFromCurrentUser: Bool {
        // This will be determined by comparing with current user
        // Implementation will be handled in the view model
        return false
    }
    
    var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }
    
    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: createdAt)
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        content = try container.decode(String.self, forKey: .content)
        sender = try container.decode(User.self, forKey: .sender)
        conversationId = try container.decode(UUID.self, forKey: .conversationId)
        
        let dateFormatter = ISO8601DateFormatter()
        if let createdAtString = try? container.decode(String.self, forKey: .createdAt),
           let createdAtDate = dateFormatter.date(from: createdAtString) {
            createdAt = createdAtDate
        } else {
            createdAt = Date()
        }
        
        if let updatedAtString = try? container.decode(String.self, forKey: .updatedAt),
           let updatedAtDate = dateFormatter.date(from: updatedAtString) {
            updatedAt = updatedAtDate
        } else {
            updatedAt = Date()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(content, forKey: .content)
        try container.encode(sender, forKey: .sender)
        try container.encode(conversationId, forKey: .conversationId)
        
        let dateFormatter = ISO8601DateFormatter()
        try container.encode(dateFormatter.string(from: createdAt), forKey: .createdAt)
        try container.encode(dateFormatter.string(from: updatedAt), forKey: .updatedAt)
    }
}

// MARK: - Send Message Request
struct SendMessageRequest: Codable {
    let content: String
}

// MARK: - WebSocket Message Types
enum WebSocketMessageType: String, Codable {
    case newMessage = "new_message"
    case userJoined = "user_joined"
    case userLeft = "user_left"
    case typing = "typing"
    case stopTyping = "stop_typing"
}

struct WebSocketMessage: Codable {
    let type: WebSocketMessageType
    let data: WebSocketMessageData
}

struct WebSocketMessageData: Codable {
    let message: Message?
    let user: User?
    
    init(message: Message? = nil, user: User? = nil) {
        self.message = message
        self.user = user
    }
}
