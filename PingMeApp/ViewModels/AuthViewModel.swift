import Foundation
import SwiftUI

// MARK: - Authentication View Model
@MainActor
class AuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorHandler = ErrorHandler()
    
    private let authService = AuthService.shared
    
    init() {
        checkAuthenticationStatus()
    }
    
    // MARK: - Check Authentication Status
    func checkAuthenticationStatus() {
        isLoading = true
        
        if authService.isAuthenticated() {
            currentUser = authService.getStoredUser()
            isAuthenticated = true
            
            // Validate token in background
            Task {
                do {
                    let user = try await authService.validateToken() ? 
                        authService.getStoredUser() : nil
                    
                    if let user = user {
                        currentUser = user
                        isAuthenticated = true
                    } else {
                        await signOut()
                    }
                } catch {
                    errorHandler.handle(error)
                    await signOut()
                }
                isLoading = false
            }
        } else {
            isAuthenticated = false
            currentUser = nil
            isLoading = false
        }
    }
    
    // MARK: - Sign In
    func signIn(email: String, password: String) async {
        guard !isLoading else { return }
        
        // Validate input
        guard !email.isEmpty, !password.isEmpty else {
            errorHandler.handle(AppError.validationError("Email and password are required"))
            return
        }
        
        guard AuthService.isValidEmail(email) else {
            errorHandler.handle(AppError.validationError("Please enter a valid email address"))
            return
        }
        
        isLoading = true
        
        do {
            let response = try await authService.login(email: email, password: password)
            currentUser = response.user
            isAuthenticated = true
            
            if AppConfig.isDebugMode {
                print("✅ User signed in successfully: \(response.user.username)")
            }
        } catch {
            errorHandler.handle(error)
        }
        
        isLoading = false
    }
    
    // MARK: - Sign Up
    func signUp(username: String, email: String, password: String, confirmPassword: String) async {
        guard !isLoading else { return }
        
        // Validate input
        guard !username.isEmpty, !email.isEmpty, !password.isEmpty, !confirmPassword.isEmpty else {
            errorHandler.handle(AppError.validationError("All fields are required"))
            return
        }
        
        guard password == confirmPassword else {
            errorHandler.handle(AppError.validationError("Passwords do not match"))
            return
        }
        
        guard AuthService.isValidEmail(email) else {
            errorHandler.handle(AppError.validationError("Please enter a valid email address"))
            return
        }
        
        let usernameValidation = AuthService.isValidUsername(username)
        guard usernameValidation.isValid else {
            errorHandler.handle(AppError.validationError(usernameValidation.errorMessage ?? "Invalid username"))
            return
        }
        
        let passwordValidation = AuthService.isValidPassword(password)
        guard passwordValidation.isValid else {
            errorHandler.handle(AppError.validationError(passwordValidation.errorMessage ?? "Invalid password"))
            return
        }
        
        isLoading = true
        
        do {
            let response = try await authService.register(
                username: username,
                email: email,
                password: password
            )
            currentUser = response.user
            isAuthenticated = true
            
            if AppConfig.isDebugMode {
                print("✅ User registered successfully: \(response.user.username)")
            }
        } catch {
            errorHandler.handle(error)
        }
        
        isLoading = false
    }
    
    // MARK: - Sign Out
    func signOut() async {
        guard !isLoading else { return }
        
        isLoading = true
        
        do {
            try await authService.logout()
            currentUser = nil
            isAuthenticated = false
            
            if AppConfig.isDebugMode {
                print("✅ User signed out successfully")
            }
        } catch {
            errorHandler.handle(error)
            // Force sign out even if API call fails
            currentUser = nil
            isAuthenticated = false
        }
        
        isLoading = false
    }
    
    // MARK: - Refresh User Data
    func refreshUserData() async {
        guard isAuthenticated, !isLoading else { return }
        
        do {
            let user = try await authService.getCurrentUser()
            currentUser = user
            
            if AppConfig.isDebugMode {
                print("✅ User data refreshed: \(user.username)")
            }
        } catch {
            errorHandler.handle(error)
            
            // If unauthorized, sign out
            if let appError = error as? AppError, appError == .unauthorized {
                await signOut()
            }
        }
    }
    
    // MARK: - Validate Token
    func validateToken() async -> Bool {
        guard isAuthenticated else { return false }
        
        do {
            let isValid = try await authService.validateToken()
            if !isValid {
                await signOut()
            }
            return isValid
        } catch {
            errorHandler.handle(error)
            await signOut()
            return false
        }
    }
}

// MARK: - Authentication State
extension AuthViewModel {
    var isSignedIn: Bool {
        return isAuthenticated && currentUser != nil
    }
    
    var userDisplayName: String {
        return currentUser?.username ?? "User"
    }
    
    var userEmail: String {
        return currentUser?.email ?? ""
    }
}
