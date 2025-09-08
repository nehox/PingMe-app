import Foundation
import Network

// MARK: - WebSocket Service
class WebSocketService: ObservableObject {
    static let shared = WebSocketService()
    
    private var webSocketTask: URLSessionWebSocketTask?
    private var session: URLSession?
    private var conversationId: UUID?
    private var isConnecting = false
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = AppConfig.websocketMaxReconnectAttempts
    private let reconnectDelay = AppConfig.websocketReconnectDelay
    
    // Network monitoring
    private let networkMonitor = NWPathMonitor()
    private let networkQueue = DispatchQueue(label: "NetworkMonitor")
    
    // Callbacks
    var onMessageReceived: ((Message) -> Void)?
    var onUserJoined: ((User) -> Void)?
    var onUserLeft: ((User) -> Void)?
    var onConnectionStatusChanged: ((Bool) -> Void)?
    var onError: ((Error) -> Void)?
    
    @Published var isConnected = false
    @Published var connectionStatus: ConnectionStatus = .disconnected
    
    enum ConnectionStatus {
        case disconnected
        case connecting
        case connected
        case reconnecting
        case failed
    }
    
    private init() {
        setupNetworkMonitoring()
    }
    
    deinit {
        disconnect()
        networkMonitor.cancel()
    }
    
    // MARK: - Network Monitoring
    private func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                if path.status == .satisfied && !self?.isConnected ?? false {
                    // Network became available, attempt to reconnect
                    if let conversationId = self?.conversationId {
                        self?.connect(to: conversationId)
                    }
                } else if path.status != .satisfied && self?.isConnected ?? false {
                    // Network became unavailable
                    self?.handleDisconnection()
                }
            }
        }
        networkMonitor.start(queue: networkQueue)
    }
    
    // MARK: - Connect to WebSocket
    func connect(to conversationId: UUID) {
        guard !isConnecting else { return }
        
        // Disconnect any existing connection
        disconnect()
        
        self.conversationId = conversationId
        isConnecting = true
        connectionStatus = .connecting
        
        // Get auth token
        guard let token = KeychainHelper.loadAuthToken() else {
            handleConnectionError(AppError.unauthorized)
            return
        }
        
        // Create WebSocket URL
        let wsURLString = "\(AppConfig.webSocketURL)\(AppConfig.Endpoints.webSocketChat(conversationId: conversationId))"
        guard let wsURL = URL(string: wsURLString) else {
            handleConnectionError(AppError.invalidResponse)
            return
        }
        
        // Create URL request with auth header
        var request = URLRequest(url: wsURL)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        // Create session and WebSocket task
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30.0
        session = URLSession(configuration: config, delegate: nil, delegateQueue: OperationQueue())
        
        webSocketTask = session?.webSocketTask(with: request)
        webSocketTask?.resume()
        
        // Start listening for messages
        listenForMessages()
        
        // Send ping to establish connection
        sendPing()
        
        if AppConfig.isDebugMode {
            print("🔌 Attempting to connect to WebSocket: \(wsURLString)")
        }
    }
    
    // MARK: - Disconnect from WebSocket
    func disconnect() {
        isConnecting = false
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        session?.invalidateAndCancel()
        session = nil
        conversationId = nil
        reconnectAttempts = 0
        
        DispatchQueue.main.async {
            self.isConnected = false
            self.connectionStatus = .disconnected
            self.onConnectionStatusChanged?(false)
        }
        
        if AppConfig.isDebugMode {
            print("🔌 WebSocket disconnected")
        }
    }
    
    // MARK: - Listen for Messages
    private func listenForMessages() {
        webSocketTask?.receive { [weak self] result in
            switch result {
            case .success(let message):
                self?.handleWebSocketMessage(message)
            case .failure(let error):
                self?.handleConnectionError(error)
            }
        }
    }
    
    // MARK: - Handle WebSocket Message
    private func handleWebSocketMessage(_ message: URLSessionWebSocketTask.Message) {
        switch message {
        case .string(let text):
            handleTextMessage(text)
        case .data(let data):
            handleDataMessage(data)
        @unknown default:
            if AppConfig.isDebugMode {
                print("🔌 Unknown WebSocket message type")
            }
        }
        
        // Continue listening for more messages
        listenForMessages()
    }
    
    // MARK: - Handle Text Message
    private func handleTextMessage(_ text: String) {
        guard let data = text.data(using: .utf8) else { return }
        handleDataMessage(data)
    }
    
    // MARK: - Handle Data Message
    private func handleDataMessage(_ data: Data) {
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let webSocketMessage = try decoder.decode(WebSocketMessage.self, from: data)
            
            DispatchQueue.main.async {
                self.processWebSocketMessage(webSocketMessage)
            }
            
        } catch {
            if AppConfig.isDebugMode {
                print("🔌 Failed to decode WebSocket message: \(error)")
                print("🔌 Raw message: \(String(data: data, encoding: .utf8) ?? "nil")")
            }
        }
    }
    
    // MARK: - Process WebSocket Message
    private func processWebSocketMessage(_ webSocketMessage: WebSocketMessage) {
        // Update connection status if not already connected
        if !isConnected {
            isConnected = true
            connectionStatus = .connected
            reconnectAttempts = 0
            onConnectionStatusChanged?(true)
            
            if AppConfig.isDebugMode {
                print("🔌 WebSocket connected successfully")
            }
        }
        
        switch webSocketMessage.type {
        case .newMessage:
            if let message = webSocketMessage.data.message {
                onMessageReceived?(message)
            }
        case .userJoined:
            if let user = webSocketMessage.data.user {
                onUserJoined?(user)
            }
        case .userLeft:
            if let user = webSocketMessage.data.user {
                onUserLeft?(user)
            }
        case .typing, .stopTyping:
            // Handle typing indicators if needed
            break
        }
    }
    
    // MARK: - Send Message
    func sendMessage(_ message: WebSocketMessage) {
        guard isConnected else {
            if AppConfig.isDebugMode {
                print("🔌 Cannot send message: WebSocket not connected")
            }
            return
        }
        
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(message)
            let string = String(data: data, encoding: .utf8) ?? ""
            
            webSocketTask?.send(.string(string)) { error in
                if let error = error {
                    DispatchQueue.main.async {
                        self.handleConnectionError(error)
                    }
                }
            }
        } catch {
            handleConnectionError(error)
        }
    }
    
    // MARK: - Send Ping
    private func sendPing() {
        webSocketTask?.sendPing { [weak self] error in
            if let error = error {
                self?.handleConnectionError(error)
            }
        }
    }
    
    // MARK: - Handle Connection Error
    private func handleConnectionError(_ error: Error) {
        DispatchQueue.main.async {
            self.isConnecting = false
            
            if self.isConnected {
                self.handleDisconnection()
            } else {
                self.connectionStatus = .failed
                self.onConnectionStatusChanged?(false)
            }
            
            self.onError?(error)
            
            if AppConfig.isDebugMode {
                print("🔌 WebSocket error: \(error)")
            }
            
            // Attempt to reconnect if not at max attempts
            if self.reconnectAttempts < self.maxReconnectAttempts {
                self.scheduleReconnect()
            }
        }
    }
    
    // MARK: - Handle Disconnection
    private func handleDisconnection() {
        isConnected = false
        connectionStatus = .disconnected
        onConnectionStatusChanged?(false)
        
        // Attempt to reconnect
        if reconnectAttempts < maxReconnectAttempts {
            scheduleReconnect()
        }
    }
    
    // MARK: - Schedule Reconnect
    private func scheduleReconnect() {
        guard let conversationId = conversationId else { return }
        
        reconnectAttempts += 1
        connectionStatus = .reconnecting
        
        if AppConfig.isDebugMode {
            print("🔌 Scheduling reconnect attempt \(reconnectAttempts)/\(maxReconnectAttempts)")
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + reconnectDelay) {
            if self.reconnectAttempts <= self.maxReconnectAttempts && !self.isConnected {
                self.connect(to: conversationId)
            }
        }
    }
    
    // MARK: - Send Typing Indicator
    func sendTypingIndicator(isTyping: Bool) {
        let messageType: WebSocketMessageType = isTyping ? .typing : .stopTyping
        let wsMessage = WebSocketMessage(
            type: messageType,
            data: WebSocketMessageData()
        )
        sendMessage(wsMessage)
    }
}

// MARK: - Connection Status Helpers
extension WebSocketService {
    var connectionStatusText: String {
        switch connectionStatus {
        case .disconnected:
            return "Disconnected"
        case .connecting:
            return "Connecting..."
        case .connected:
            return "Connected"
        case .reconnecting:
            return "Reconnecting..."
        case .failed:
            return "Connection Failed"
        }
    }
    
    var canSendMessages: Bool {
        return isConnected && connectionStatus == .connected
    }
}
