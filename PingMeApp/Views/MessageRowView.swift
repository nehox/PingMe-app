import SwiftUI

struct MessageRowView: View {
    let message: Message
    let isFromCurrentUser: Bool
    let showSenderName: Bool
    let onDelete: (Message) -> Void
    
    @State private var showingDeleteAlert = false
    
    var body: some View {
        HStack {
            if isFromCurrentUser {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: isFromCurrentUser ? .trailing : .leading, spacing: 2) {
                if showSenderName && !isFromCurrentUser {
                    Text(message.sender.username)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 4)
                }
                
                HStack(alignment: .bottom, spacing: 4) {
                    if isFromCurrentUser {
                        Text(message.timeString)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    
                    Text(message.content)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(isFromCurrentUser ? .blue : .gray.opacity(0.1))
                        .foregroundStyle(isFromCurrentUser ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .contextMenu {
                            Button("Copy") {
                                UIPasteboard.general.string = message.content
                            }
                            
                            if isFromCurrentUser {
                                Button("Delete", role: .destructive) {
                                    showingDeleteAlert = true
                                }
                            }
                        }
                    
                    if !isFromCurrentUser {
                        Text(message.timeString)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            
            if !isFromCurrentUser {
                Spacer(minLength: 60)
            }
        }
        .alert("Delete Message", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                onDelete(message)
            }
        } message: {
            Text("Are you sure you want to delete this message?")
        }
    }
}

// MARK: - Message Extensions
extension Message {
    var timeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: createdAt)
    }
}

#Preview {
    VStack(spacing: 16) {
        // Current user message
        MessageRowView(
            message: Message(
                id: UUID(),
                content: "Hey there! How are you doing today?",
                sender: User(id: UUID(), username: "currentuser", email: "user@example.com", createdAt: Date(), updatedAt: Date()),
                conversationId: UUID(),
                createdAt: Date(),
                updatedAt: Date()
            ),
            isFromCurrentUser: true,
            showSenderName: false,
            onDelete: { _ in }
        )
        
        // Other user message
        MessageRowView(
            message: Message(
                id: UUID(),
                content: "I'm doing great! Thanks for asking. What about you?",
                sender: User(id: UUID(), username: "johndoe", email: "john@example.com", createdAt: Date(), updatedAt: Date()),
                conversationId: UUID(),
                createdAt: Date().addingTimeInterval(60),
                updatedAt: Date().addingTimeInterval(60)
            ),
            isFromCurrentUser: false,
            showSenderName: true,
            onDelete: { _ in }
        )
        
        // Long message
        MessageRowView(
            message: Message(
                id: UUID(),
                content: "This is a much longer message to test how the message bubbles handle multi-line text content. It should wrap properly and maintain good readability.",
                sender: User(id: UUID(), username: "johndoe", email: "john@example.com", createdAt: Date(), updatedAt: Date()),
                conversationId: UUID(),
                createdAt: Date().addingTimeInterval(120),
                updatedAt: Date().addingTimeInterval(120)
            ),
            isFromCurrentUser: false,
            showSenderName: false,
            onDelete: { _ in }
        )
    }
    .padding()
}
