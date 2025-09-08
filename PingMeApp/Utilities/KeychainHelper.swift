import Foundation
import Security

// MARK: - Keychain Helper
class KeychainHelper {
    
    // MARK: - Save Data to Keychain
    static func save(data: Data, for key: String) -> Bool {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key,
            kSecValueData: data,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        
        // Delete any existing item first
        SecItemDelete(query as CFDictionary)
        
        // Add the new item
        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }
    
    // MARK: - Load Data from Keychain
    static func load(for key: String) -> Data? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        
        var dataTypeRef: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &dataTypeRef)
        
        if status == errSecSuccess {
            return dataTypeRef as? Data
        }
        
        return nil
    }
    
    // MARK: - Delete Data from Keychain
    static func delete(for key: String) -> Bool {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount: key
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
    
    // MARK: - Save String to Keychain
    static func save(string: String, for key: String) -> Bool {
        guard let data = string.data(using: .utf8) else {
            return false
        }
        return save(data: data, for: key)
    }
    
    // MARK: - Load String from Keychain
    static func loadString(for key: String) -> String? {
        guard let data = load(for: key) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }
    
    // MARK: - Save Codable Object to Keychain
    static func save<T: Codable>(object: T, for key: String) -> Bool {
        do {
            let data = try JSONEncoder().encode(object)
            return save(data: data, for: key)
        } catch {
            if AppConfig.isDebugMode {
                print("🔑 Failed to encode object for keychain: \(error)")
            }
            return false
        }
    }
    
    // MARK: - Load Codable Object from Keychain
    static func load<T: Codable>(type: T.Type, for key: String) -> T? {
        guard let data = load(for: key) else {
            return nil
        }
        
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            if AppConfig.isDebugMode {
                print("🔑 Failed to decode object from keychain: \(error)")
            }
            return nil
        }
    }
    
    // MARK: - Check if Key Exists
    static func exists(key: String) -> Bool {
        return load(for: key) != nil
    }
    
    // MARK: - Clear All Keychain Data for App
    static func clearAll() -> Bool {
        let queries: [[CFString: Any]] = [
            [
                kSecClass: kSecClassGenericPassword,
                kSecAttrService: Bundle.main.bundleIdentifier ?? "PingMeApp"
            ],
            [
                kSecClass: kSecClassInternetPassword,
                kSecAttrServer: Bundle.main.bundleIdentifier ?? "PingMeApp"
            ]
        ]
        
        var success = true
        for query in queries {
            let status = SecItemDelete(query as CFDictionary)
            if status != errSecSuccess && status != errSecItemNotFound {
                success = false
                if AppConfig.isDebugMode {
                    print("🔑 Failed to delete keychain items: \(status)")
                }
            }
        }
        
        return success
    }
}

// MARK: - Convenience Extensions for App-Specific Keys
extension KeychainHelper {
    
    // MARK: - Auth Token Management
    static func saveAuthToken(_ token: String) -> Bool {
        return save(string: token, for: AppConfig.KeychainKeys.authToken)
    }
    
    static func loadAuthToken() -> String? {
        return loadString(for: AppConfig.KeychainKeys.authToken)
    }
    
    static func deleteAuthToken() -> Bool {
        return delete(for: AppConfig.KeychainKeys.authToken)
    }
    
    // MARK: - Current User Management
    static func saveCurrentUser(_ user: User) -> Bool {
        return save(object: user, for: AppConfig.KeychainKeys.currentUser)
    }
    
    static func loadCurrentUser() -> User? {
        return load(type: User.self, for: AppConfig.KeychainKeys.currentUser)
    }
    
    static func deleteCurrentUser() -> Bool {
        return delete(for: AppConfig.KeychainKeys.currentUser)
    }
    
    // MARK: - Check Authentication Status
    static func isAuthenticated() -> Bool {
        return exists(key: AppConfig.KeychainKeys.authToken) && 
               exists(key: AppConfig.KeychainKeys.currentUser)
    }
    
    // MARK: - Clear All Authentication Data
    static func clearAuthenticationData() -> Bool {
        let tokenDeleted = deleteAuthToken()
        let userDeleted = deleteCurrentUser()
        return tokenDeleted && userDeleted
    }
}
