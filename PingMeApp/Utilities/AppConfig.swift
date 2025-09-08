import Foundation

// MARK: - App Configuration
struct AppConfig {
    // MARK: - API Configuration
    static let baseURL = "http://localhost:8080" // Modifier cette URL selon votre backend
    static let webSocketURL = "ws://localhost:8080" // Modifier cette URL selon votre backend
    
    // MARK: - API Endpoints
    enum Endpoints {
        static let register = "/auth/register"
        static let login = "/auth/login"
        static let me = "/users/me"
        static let users = "/users"
        static let conversations = "/conversations"
        static let messages = "/messages"
        
        static func conversationMessages(conversationId: UUID) -> String {
            return "/conversations/\(conversationId.uuidString)/messages"
        }
        
        static func sendMessage(conversationId: UUID) -> String {
            return "/conversations/\(conversationId.uuidString)/messages"
        }
        
        static func webSocketChat(conversationId: UUID) -> String {
            return "/chat/\(conversationId.uuidString)"
        }
    }
    
    // MARK: - Keychain Keys
    enum KeychainKeys {
        static let authToken = "PingMeApp.authToken"
        static let currentUser = "PingMeApp.currentUser"
    }
    
    // MARK: - User Defaults Keys
    enum UserDefaultsKeys {
        static let hasSeenOnboarding = "PingMeApp.hasSeenOnboarding"
        static let lastSyncDate = "PingMeApp.lastSyncDate"
    }
    
    // MARK: - App Settings
    static let maxMessageLength = 1000
    static let messagePageSize = 50
    static let conversationPageSize = 20
    static let requestTimeout: TimeInterval = 30.0
    static let websocketReconnectDelay: TimeInterval = 5.0
    static let websocketMaxReconnectAttempts = 5
}

// MARK: - Environment Configuration
extension AppConfig {
    enum Environment: String, CaseIterable {
        case development = "development"
        case staging = "staging"
        case production = "production"
    }
    
    static var currentEnvironment: Environment {
        #if DEBUG
        return .development
        #else
        return .production
        #endif
    }
    
    static var isDebugMode: Bool {
        return currentEnvironment == .development
    }
}
