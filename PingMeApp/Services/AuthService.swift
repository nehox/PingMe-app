import Foundation

// MARK: - Authentication Service
class AuthService: ObservableObject {
    static let shared = AuthService()
    
    private let apiClient = APIClient.shared
    
    private init() {}
    
    // MARK: - Register User
    func register(username: String, email: String, password: String) async throws -> AuthResponse {
        let request = RegisterRequest(
            username: username,
            email: email,
            password: password
        )
        
        let response: AuthResponse = try await apiClient.request(
            endpoint: AppConfig.Endpoints.register,
            method: .POST,
            body: request,
            responseType: AuthResponse.self,
            requiresAuth: false
        )
        
        // Store authentication data
        _ = KeychainHelper.saveAuthToken(response.token)
        _ = KeychainHelper.saveCurrentUser(response.user)
        
        return response
    }
    
    // MARK: - Login User
    func login(email: String, password: String) async throws -> AuthResponse {
        let request = LoginRequest(
            email: email,
            password: password
        )
        
        let response: AuthResponse = try await apiClient.request(
            endpoint: AppConfig.Endpoints.login,
            method: .POST,
            body: request,
            responseType: AuthResponse.self,
            requiresAuth: false
        )
        
        // Store authentication data
        _ = KeychainHelper.saveAuthToken(response.token)
        _ = KeychainHelper.saveCurrentUser(response.user)
        
        return response
    }
    
    // MARK: - Get Current User
    func getCurrentUser() async throws -> User {
        let user: User = try await apiClient.request(
            endpoint: AppConfig.Endpoints.me,
            method: .GET,
            responseType: User.self,
            requiresAuth: true
        )
        
        // Update stored user data
        _ = KeychainHelper.saveCurrentUser(user)
        
        return user
    }
    
    // MARK: - Logout
    func logout() async throws {
        // Clear stored authentication data
        _ = KeychainHelper.clearAuthenticationData()
        
        // Optional: Call logout endpoint if your backend has one
        // try await apiClient.requestNoResponse(
        //     endpoint: "/auth/logout",
        //     method: .POST,
        //     requiresAuth: true
        // )
    }
    
    // MARK: - Check Authentication Status
    func isAuthenticated() -> Bool {
        return KeychainHelper.isAuthenticated()
    }
    
    // MARK: - Get Stored User
    func getStoredUser() -> User? {
        return KeychainHelper.loadCurrentUser()
    }
    
    // MARK: - Get Stored Token
    func getStoredToken() -> String? {
        return KeychainHelper.loadAuthToken()
    }
    
    // MARK: - Refresh User Data
    func refreshUserData() async throws -> User {
        return try await getCurrentUser()
    }
    
    // MARK: - Validate Token
    func validateToken() async throws -> Bool {
        do {
            _ = try await getCurrentUser()
            return true
        } catch {
            // Token is invalid, clear stored data
            _ = KeychainHelper.clearAuthenticationData()
            return false
        }
    }
}

// MARK: - Input Validation
extension AuthService {
    
    // MARK: - Validate Email
    static func isValidEmail(_ email: String) -> Bool {
        let emailRegex = #"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$"#
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    // MARK: - Validate Password
    static func isValidPassword(_ password: String) -> (isValid: Bool, errorMessage: String?) {
        if password.count < 8 {
            return (false, "Password must be at least 8 characters long")
        }
        
        if password.count > 128 {
            return (false, "Password must be less than 128 characters")
        }
        
        let hasUppercase = password.range(of: "[A-Z]", options: .regularExpression) != nil
        let hasLowercase = password.range(of: "[a-z]", options: .regularExpression) != nil
        let hasNumbers = password.range(of: "[0-9]", options: .regularExpression) != nil
        
        if !hasUppercase {
            return (false, "Password must contain at least one uppercase letter")
        }
        
        if !hasLowercase {
            return (false, "Password must contain at least one lowercase letter")
        }
        
        if !hasNumbers {
            return (false, "Password must contain at least one number")
        }
        
        return (true, nil)
    }
    
    // MARK: - Validate Username
    static func isValidUsername(_ username: String) -> (isValid: Bool, errorMessage: String?) {
        if username.count < 3 {
            return (false, "Username must be at least 3 characters long")
        }
        
        if username.count > 30 {
            return (false, "Username must be less than 30 characters")
        }
        
        let usernameRegex = #"^[a-zA-Z0-9_-]+$"#
        let usernamePredicate = NSPredicate(format: "SELF MATCHES %@", usernameRegex)
        
        if !usernamePredicate.evaluate(with: username) {
            return (false, "Username can only contain letters, numbers, underscores, and hyphens")
        }
        
        return (true, nil)
    }
}
