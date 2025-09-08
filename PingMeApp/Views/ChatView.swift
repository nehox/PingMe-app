import SwiftUI

struct ChatView: View {
    let conversation: Conversation
    @StateObject private var viewModel = ChatViewModel()
    @State private var showingScrollToBottom = false
    @FocusState private var messageFieldFocused: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            // Connection status indicator
            if viewModel.connectionStatus != .connected {
                HStack {
                    Image(systemName: connectionStatusIcon)
                        .foregroundStyle(connectionStatusColor)
                    
                    Text(viewModel.connectionStatusText)
                        .font(.caption)
                        .foregroundStyle(connectionStatusColor)
                    
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial)
            }
            
            // Messages
            GeometryReader { geometry in
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            if viewModel.canLoadMoreMessages && !viewModel.messages.isEmpty {
                                Button("Load More Messages") {
                                    Task {
                                        await viewModel.loadMoreMessages()
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.blue)
                                .padding()
                                .disabled(viewModel.isLoadingMoreMessages)
                            }
                            
                            ForEach(Array(viewModel.messages.enumerated()), id: \.element.id) { index, message in
                                VStack(alignment: .leading, spacing: 4) {
                                    // Date separator
                                    if viewModel.shouldShowDateSeparator(for: message, at: index) {
                                        HStack {
                                            Rectangle()
                                                .frame(height: 1)
                                                .foregroundStyle(.gray.opacity(0.3))
                                            
                                            Text(viewModel.formatDateSeparator(message.createdAt))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .padding(.horizontal, 8)
                                            
                                            Rectangle()
                                                .frame(height: 1)
                                                .foregroundStyle(.gray.opacity(0.3))
                                        }
                                        .padding(.vertical, 8)
                                    }
                                    
                                    MessageRowView(
                                        message: message,
                                        isFromCurrentUser: viewModel.isMessageFromCurrentUser(message),
                                        showSenderName: viewModel.shouldShowSenderName(for: message, at: index),
                                        onDelete: { message in
                                            Task {
                                                await viewModel.deleteMessage(message)
                                            }
                                        }
                                    )
                                }
                                .id(message.id)
                            }
                            
                            // Typing indicator
                            if !viewModel.typingUsers.isEmpty {
                                HStack {
                                    Text("\(viewModel.typingUsers.map { $0.username }.joined(separator: ", ")) is typing...")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .italic()
                                    
                                    Spacer()
                                }
                                .padding(.horizontal)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                    }
                    .defaultScrollAnchor(.bottom)
                    .onChange(of: viewModel.messages.count) { _, _ in
                        // Auto-scroll to bottom when new messages arrive
                        if let lastMessage = viewModel.messages.last {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }
            }
            
            // Message input
            VStack(spacing: 8) {
                HStack(alignment: .bottom, spacing: 12) {
                    HStack(spacing: 8) {
                        TextField("Type a message...", text: $viewModel.messageText, axis: .vertical)
                            .textFieldStyle(.plain)
                            .lineLimit(1...5)
                            .focused($messageFieldFocused)
                            .onChange(of: viewModel.messageText) { _, _ in
                                viewModel.onMessageTextChanged()
                            }
                        
                        if !viewModel.messageText.isEmpty {
                            Button(action: {
                                Task {
                                    await viewModel.sendMessage()
                                }
                            }) {
                                if viewModel.isSendingMessage {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: "arrow.up.circle.fill")
                                        .font(.title2)
                                        .foregroundStyle(viewModel.canSendMessage ? .blue : .gray)
                                }
                            }
                            .disabled(!viewModel.canSendMessage)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .background(.regularMaterial)
        }
        .navigationTitle(viewModel.conversationTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Conversation Info") {
                        // Show conversation info
                    }
                    
                    if conversation.participants.count > 2 {
                        Button("Leave Conversation", role: .destructive) {
                            // Leave conversation
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .onAppear {
            viewModel.setup(conversation: conversation)
        }
        .onDisappear {
            viewModel.disconnect()
        }
        .errorAlert(errorHandler: viewModel.errorHandler)
    }
    
    // MARK: - Connection Status Helpers
    private var connectionStatusIcon: String {
        switch viewModel.connectionStatus {
        case .disconnected:
            return "wifi.slash"
        case .connecting:
            return "wifi.exclamationmark"
        case .connected:
            return "wifi"
        case .reconnecting:
            return "arrow.clockwise"
        case .failed:
            return "exclamationmark.triangle"
        }
    }
    
    private var connectionStatusColor: Color {
        switch viewModel.connectionStatus {
        case .disconnected, .failed:
            return .red
        case .connecting, .reconnecting:
            return .orange
        case .connected:
            return .green
        }
    }
}

#Preview {
    NavigationStack {
        ChatView(conversation: Conversation(
            id: UUID(),
            title: "John Doe",
            participants: [
                User(id: UUID(), username: "johndoe", email: "john@example.com", createdAt: Date(), updatedAt: Date()),
                User(id: UUID(), username: "currentuser", email: "user@example.com", createdAt: Date(), updatedAt: Date())
            ],
            lastMessage: nil,
            createdAt: Date(),
            updatedAt: Date()
        ))
    }
}
