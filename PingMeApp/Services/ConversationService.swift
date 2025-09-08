import Foundation

// MARK: - Conversation Service
class ConversationService: ObservableObject {
    static let shared = ConversationService()
    
    private let apiClient = APIClient.shared
    
    private init() {}
    
    // MARK: - Get All Conversations
    func getConversations() async throws -> [Conversation] {
        let conversations: [Conversation] = try await apiClient.request(
            endpoint: AppConfig.Endpoints.conversations,
            method: .GET,
            responseType: [Conversation].self,
            requiresAuth: true
        )
        
        return conversations.sorted { $0.updatedAt > $1.updatedAt }
    }
    
    // MARK: - Get Conversation by ID
    func getConversation(id: UUID) async throws -> Conversation {
        let conversation: Conversation = try await apiClient.request(
            endpoint: "\(AppConfig.Endpoints.conversations)/\(id.uuidString)",
            method: .GET,
            responseType: Conversation.self,
            requiresAuth: true
        )
        
        return conversation
    }
    
    // MARK: - Create New Conversation
    func createConversation(title: String?, participantIds: [UUID]) async throws -> Conversation {
        let request = CreateConversationRequest(
            title: title,
            participantIds: participantIds
        )
        
        let conversation: Conversation = try await apiClient.request(
            endpoint: AppConfig.Endpoints.conversations,
            method: .POST,
            body: request,
            responseType: Conversation.self,
            requiresAuth: true
        )
        
        return conversation
    }
    
    // MARK: - Create Conversation with User
    func createConversationWithUser(userId: UUID, title: String? = nil) async throws -> Conversation {
        guard let currentUser = KeychainHelper.loadCurrentUser() else {
            throw AppError.unauthorized
        }
        
        // Don't include current user in participantIds as the backend should handle this
        let participantIds = [userId]
        
        return try await createConversation(title: title, participantIds: participantIds)
    }
    
    // MARK: - Search Conversations
    func searchConversations(query: String) async throws -> [Conversation] {
        let allConversations = try await getConversations()
        
        if query.isEmpty {
            return allConversations
        }
        
        return allConversations.filter { conversation in
            // Search in conversation title
            if let title = conversation.title?.lowercased(),
               title.contains(query.lowercased()) {
                return true
            }
            
            // Search in participant names
            let participantNames = conversation.participants.map { $0.username.lowercased() }
            for name in participantNames {
                if name.contains(query.lowercased()) {
                    return true
                }
            }
            
            // Search in last message content
            if let lastMessage = conversation.lastMessage?.content.lowercased(),
               lastMessage.contains(query.lowercased()) {
                return true
            }
            
            return false
        }
    }
    
    // MARK: - Get Users for New Conversation
    func getAvailableUsers() async throws -> [User] {
        let users: [User] = try await apiClient.request(
            endpoint: AppConfig.Endpoints.users,
            method: .GET,
            responseType: [User].self,
            requiresAuth: true
        )
        
        // Filter out current user
        guard let currentUser = KeychainHelper.loadCurrentUser() else {
            return users
        }
        
        return users.filter { $0.id != currentUser.id }
    }
    
    // MARK: - Update Conversation Title
    func updateConversationTitle(conversationId: UUID, title: String) async throws -> Conversation {
        struct UpdateTitleRequest: Codable {
            let title: String
        }
        
        let request = UpdateTitleRequest(title: title)
        
        let conversation: Conversation = try await apiClient.request(
            endpoint: "\(AppConfig.Endpoints.conversations)/\(conversationId.uuidString)",
            method: .PATCH,
            body: request,
            responseType: Conversation.self,
            requiresAuth: true
        )
        
        return conversation
    }
    
    // MARK: - Leave Conversation
    func leaveConversation(conversationId: UUID) async throws {
        try await apiClient.requestNoResponse(
            endpoint: "\(AppConfig.Endpoints.conversations)/\(conversationId.uuidString)/leave",
            method: .POST,
            requiresAuth: true
        )
    }
    
    // MARK: - Add Participant to Conversation
    func addParticipant(conversationId: UUID, userId: UUID) async throws -> Conversation {
        struct AddParticipantRequest: Codable {
            let userId: UUID
            
            enum CodingKeys: String, CodingKey {
                case userId = "user_id"
            }
        }
        
        let request = AddParticipantRequest(userId: userId)
        
        let conversation: Conversation = try await apiClient.request(
            endpoint: "\(AppConfig.Endpoints.conversations)/\(conversationId.uuidString)/participants",
            method: .POST,
            body: request,
            responseType: Conversation.self,
            requiresAuth: true
        )
        
        return conversation
    }
    
    // MARK: - Remove Participant from Conversation
    func removeParticipant(conversationId: UUID, userId: UUID) async throws -> Conversation {
        let conversation: Conversation = try await apiClient.request(
            endpoint: "\(AppConfig.Endpoints.conversations)/\(conversationId.uuidString)/participants/\(userId.uuidString)",
            method: .DELETE,
            responseType: Conversation.self,
            requiresAuth: true
        )
        
        return conversation
    }
}

// MARK: - Conversation Helpers
extension ConversationService {
    
    // MARK: - Find Existing Conversation with User
    func findExistingConversationWithUser(userId: UUID) async throws -> Conversation? {
        let conversations = try await getConversations()
        
        // Look for a direct conversation (only 2 participants)
        return conversations.first { conversation in
            conversation.participants.count == 2 &&
            conversation.participants.contains { $0.id == userId }
        }
    }
    
    // MARK: - Get or Create Conversation with User
    func getOrCreateConversationWithUser(userId: UUID) async throws -> Conversation {
        // First, try to find existing conversation
        if let existingConversation = try await findExistingConversationWithUser(userId: userId) {
            return existingConversation
        }
        
        // If no existing conversation, create a new one
        return try await createConversationWithUser(userId: userId)
    }
}
