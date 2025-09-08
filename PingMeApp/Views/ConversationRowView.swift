import SwiftUI

struct ConversationRowView: View {
    let conversation: Conversation
    let title: String
    let subtitle: String
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(.blue.opacity(0.1))
                    .frame(width: 50, height: 50)
                
                if conversation.participants.count > 2 {
                    Image(systemName: "person.2.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.blue)
                } else {
                    Image(systemName: "person.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.blue)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(title)
                        .font(.headline)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if let lastMessage = conversation.lastMessage {
                        Text(conversation.lastMessageTime)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    List {
        ConversationRowView(
            conversation: Conversation(
                id: UUID(),
                title: "John Doe",
                participants: [
                    User(id: UUID(), username: "johndoe", email: "john@example.com", createdAt: Date(), updatedAt: Date()),
                    User(id: UUID(), username: "currentuser", email: "user@example.com", createdAt: Date(), updatedAt: Date())
                ],
                lastMessage: Message(
                    id: UUID(),
                    content: "Hey there! How are you doing?",
                    sender: User(id: UUID(), username: "johndoe", email: "john@example.com", createdAt: Date(), updatedAt: Date()),
                    conversationId: UUID(),
                    createdAt: Date().addingTimeInterval(-3600),
                    updatedAt: Date().addingTimeInterval(-3600)
                ),
                createdAt: Date().addingTimeInterval(-86400),
                updatedAt: Date().addingTimeInterval(-3600)
            ),
            title: "John Doe",
            subtitle: "johndoe: Hey there! How are you doing?"
        )
    }
    .listStyle(.plain)
}
