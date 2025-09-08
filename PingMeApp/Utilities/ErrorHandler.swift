import Foundation
import SwiftUI

// MARK: - App Error Types
enum AppError: LocalizedError, Equatable {
    case networkError(String)
    case authenticationError(String)
    case validationError(String)
    case serverError(String)
    case unknownError(String)
    case noInternetConnection
    case requestTimeout
    case invalidResponse
    case unauthorized
    case forbidden
    case notFound
    case internalServerError
    
    var errorDescription: String? {
        switch self {
        case .networkError(let message):
            return "Network Error: \(message)"
        case .authenticationError(let message):
            return "Authentication Error: \(message)"
        case .validationError(let message):
            return "Validation Error: \(message)"
        case .serverError(let message):
            return "Server Error: \(message)"
        case .unknownError(let message):
            return "Unknown Error: \(message)"
        case .noInternetConnection:
            return "No internet connection. Please check your network settings."
        case .requestTimeout:
            return "Request timed out. Please try again."
        case .invalidResponse:
            return "Invalid response from server. Please try again."
        case .unauthorized:
            return "You are not authorized to perform this action."
        case .forbidden:
            return "Access forbidden. Please check your permissions."
        case .notFound:
            return "The requested resource was not found."
        case .internalServerError:
            return "Internal server error. Please try again later."
        }
    }
    
    var failureReason: String? {
        switch self {
        case .networkError(_):
            return "Network connectivity issue"
        case .authenticationError(_):
            return "Authentication failed"
        case .validationError(_):
            return "Input validation failed"
        case .serverError(_):
            return "Server encountered an error"
        case .unknownError(_):
            return "An unexpected error occurred"
        case .noInternetConnection:
            return "No internet connection available"
        case .requestTimeout:
            return "Request took too long to complete"
        case .invalidResponse:
            return "Server returned invalid data"
        case .unauthorized:
            return "Authentication credentials are invalid"
        case .forbidden:
            return "Insufficient privileges"
        case .notFound:
            return "Resource does not exist"
        case .internalServerError:
            return "Server internal error"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .networkError(_), .noInternetConnection:
            return "Check your internet connection and try again."
        case .authenticationError(_), .unauthorized:
            return "Please log in again."
        case .validationError(_):
            return "Please check your input and try again."
        case .serverError(_), .internalServerError:
            return "Please try again later."
        case .requestTimeout:
            return "Check your connection and try again."
        case .invalidResponse:
            return "Please try again or contact support."
        case .forbidden:
            return "Contact your administrator for access."
        case .notFound:
            return "The item you're looking for may have been moved or deleted."
        case .unknownError(_):
            return "Please try again or contact support if the problem persists."
        }
    }
}

// MARK: - Error Handler
@MainActor
class ErrorHandler: ObservableObject {
    @Published var currentError: AppError?
    @Published var showingError = false
    
    func handle(_ error: Error) {
        let appError = mapToAppError(error)
        currentError = appError
        showingError = true
        
        // Log error for debugging
        if AppConfig.isDebugMode {
            print("🚨 Error occurred: \(appError.localizedDescription)")
            if let failureReason = appError.failureReason {
                print("   Reason: \(failureReason)")
            }
            if let recoverySuggestion = appError.recoverySuggestion {
                print("   Suggestion: \(recoverySuggestion)")
            }
        }
    }
    
    private func mapToAppError(_ error: Error) -> AppError {
        if let appError = error as? AppError {
            return appError
        }
        
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return .noInternetConnection
            case .timedOut:
                return .requestTimeout
            case .cannotParseResponse:
                return .invalidResponse
            default:
                return .networkError(urlError.localizedDescription)
            }
        }
        
        return .unknownError(error.localizedDescription)
    }
    
    func clearError() {
        currentError = nil
        showingError = false
    }
}

// MARK: - HTTP Status Code Mapping
extension AppError {
    static func fromHTTPStatusCode(_ statusCode: Int, message: String? = nil) -> AppError {
        let defaultMessage = message ?? "An error occurred"
        
        switch statusCode {
        case 400:
            return .validationError(defaultMessage)
        case 401:
            return .unauthorized
        case 403:
            return .forbidden
        case 404:
            return .notFound
        case 500:
            return .internalServerError
        case 400..<500:
            return .validationError(defaultMessage)
        case 500..<600:
            return .serverError(defaultMessage)
        default:
            return .unknownError(defaultMessage)
        }
    }
}

// MARK: - SwiftUI Error Alert Extension
extension View {
    func errorAlert(errorHandler: ErrorHandler) -> some View {
        self.alert("Error", isPresented: $errorHandler.showingError) {
            Button("OK") {
                errorHandler.clearError()
            }
        } message: {
            if let error = errorHandler.currentError {
                VStack(alignment: .leading, spacing: 8) {
                    Text(error.localizedDescription)
                    if let suggestion = error.recoverySuggestion {
                        Text(suggestion)
                            .font(.caption)
                    }
                }
            }
        }
    }
}
