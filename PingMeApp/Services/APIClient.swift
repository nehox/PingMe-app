import Foundation

// MARK: - API Client
class APIClient {
    static let shared = APIClient()
    
    private let session: URLSession
    private let baseURL: URL
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = AppConfig.requestTimeout
        config.timeoutIntervalForResource = AppConfig.requestTimeout * 2
        self.session = URLSession(configuration: config)
        self.baseURL = URL(string: AppConfig.baseURL)!
    }
    
    // MARK: - HTTP Methods
    enum HTTPMethod: String {
        case GET = "GET"
        case POST = "POST"
        case PUT = "PUT"
        case DELETE = "DELETE"
        case PATCH = "PATCH"
    }
    
    // MARK: - Request Building
    private func buildRequest(
        endpoint: String,
        method: HTTPMethod,
        body: Data? = nil,
        requiresAuth: Bool = false
    ) throws -> URLRequest {
        let url = baseURL.appendingPathComponent(endpoint)
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        if requiresAuth {
            guard let token = KeychainHelper.loadAuthToken() else {
                throw AppError.unauthorized
            }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        if let body = body {
            request.httpBody = body
        }
        
        return request
    }
    
    // MARK: - Generic Request Method
    func request<T: Codable>(
        endpoint: String,
        method: HTTPMethod = .GET,
        body: Encodable? = nil,
        responseType: T.Type,
        requiresAuth: Bool = false
    ) async throws -> T {
        var requestBody: Data?
        
        if let body = body {
            do {
                requestBody = try JSONEncoder().encode(body)
            } catch {
                throw AppError.validationError("Failed to encode request body")
            }
        }
        
        let request = try buildRequest(
            endpoint: endpoint,
            method: method,
            body: requestBody,
            requiresAuth: requiresAuth
        )
        
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw AppError.invalidResponse
            }
            
            // Handle HTTP status codes
            switch httpResponse.statusCode {
            case 200...299:
                break // Success
            case 401:
                // Clear stored authentication data on 401
                _ = KeychainHelper.clearAuthenticationData()
                throw AppError.unauthorized
            default:
                let errorMessage = try? JSONDecoder().decode(ErrorResponse.self, from: data)
                throw AppError.fromHTTPStatusCode(
                    httpResponse.statusCode,
                    message: errorMessage?.message
                )
            }
            
            // Decode response
            do {
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                return try decoder.decode(responseType, from: data)
            } catch {
                if AppConfig.isDebugMode {
                    print("🔍 Decode error: \(error)")
                    print("🔍 Response data: \(String(data: data, encoding: .utf8) ?? "nil")")
                }
                throw AppError.invalidResponse
            }
            
        } catch let error as AppError {
            throw error
        } catch let urlError as URLError {
            throw AppError.networkError(urlError.localizedDescription)
        } catch {
            throw AppError.unknownError(error.localizedDescription)
        }
    }
    
    // MARK: - Request without response body
    func requestNoResponse(
        endpoint: String,
        method: HTTPMethod = .GET,
        body: Encodable? = nil,
        requiresAuth: Bool = false
    ) async throws {
        var requestBody: Data?
        
        if let body = body {
            do {
                requestBody = try JSONEncoder().encode(body)
            } catch {
                throw AppError.validationError("Failed to encode request body")
            }
        }
        
        let request = try buildRequest(
            endpoint: endpoint,
            method: method,
            body: requestBody,
            requiresAuth: requiresAuth
        )
        
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw AppError.invalidResponse
            }
            
            // Handle HTTP status codes
            switch httpResponse.statusCode {
            case 200...299:
                return // Success
            case 401:
                _ = KeychainHelper.clearAuthenticationData()
                throw AppError.unauthorized
            default:
                let errorMessage = try? JSONDecoder().decode(ErrorResponse.self, from: data)
                throw AppError.fromHTTPStatusCode(
                    httpResponse.statusCode,
                    message: errorMessage?.message
                )
            }
            
        } catch let error as AppError {
            throw error
        } catch let urlError as URLError {
            throw AppError.networkError(urlError.localizedDescription)
        } catch {
            throw AppError.unknownError(error.localizedDescription)
        }
    }
    
    // MARK: - Health Check
    func healthCheck() async throws -> Bool {
        let url = baseURL.appendingPathComponent("/health")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 10.0
        
        do {
            let (_, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                return false
            }
            
            return httpResponse.statusCode == 200
        } catch {
            return false
        }
    }
}

// MARK: - Error Response Model
private struct ErrorResponse: Codable {
    let message: String
    let code: String?
}
