import Foundation

// MARK: - Conversation Model
struct Conversation: Codable, Identifiable, Equatable {
    let id: UUID
    let title: String?
    let participants: [User]
    let lastMessage: Message?
    let createdAt: Date
    let updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case participants
        case lastMessage = "last_message"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
    
    var displayTitle: String {
        if let title = title, !title.isEmpty {
            return title
        }
        
        // Generate title from participants
        let participantNames = participants.map { $0.username }
        return participantNames.joined(separator: ", ")
    }
    
    var lastMessageText: String {
        lastMessage?.content ?? "No messages yet"
    }
    
    var lastMessageTime: String {
        guard let lastMessage = lastMessage else { return "" }
        
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastMessage.createdAt, relativeTo: Date())
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        participants = try container.decode([User].self, forKey: .participants)
        lastMessage = try container.decodeIfPresent(Message.self, forKey: .lastMessage)
        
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
        try container.encodeIfPresent(title, forKey: .title)
        try container.encode(participants, forKey: .participants)
        try container.encodeIfPresent(lastMessage, forKey: .lastMessage)
        
        let dateFormatter = ISO8601DateFormatter()
        try container.encode(dateFormatter.string(from: createdAt), forKey: .createdAt)
        try container.encode(dateFormatter.string(from: updatedAt), forKey: .updatedAt)
    }
}

// MARK: - Create Conversation Request
struct CreateConversationRequest: Codable {
    let title: String?
    let participantIds: [UUID]
    
    enum CodingKeys: String, CodingKey {
        case title
        case participantIds = "participant_ids"
    }
}
