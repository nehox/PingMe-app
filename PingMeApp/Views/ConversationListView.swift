import SwiftUI

struct ConversationListView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = ConversationListViewModel()
    @State private var showingNewConversation = false
    @State private var showingProfile = false
    
    var body: some View {
        NavigationStack {
            VStack {
                if viewModel.isLoading && viewModel.conversations.isEmpty {
                    // Loading state
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Loading conversations...")
                            .foregroundStyle(.secondary)
                    }
                } else if viewModel.displayedConversations.isEmpty {
                    // Empty state
                    VStack(spacing: 16) {
                        Image(systemName: "message.circle")
                            .font(.system(size: 60))
                            .foregroundStyle(.gray)
                        
                        Text(viewModel.isSearching ? "No conversations found" : "No conversations yet")
                            .font(.title2)
                            .fontWeight(.medium)
                        
                        Text(viewModel.isSearching ? 
                             "Try adjusting your search" : 
                             "Start a new conversation to get chatting")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        
                        if !viewModel.isSearching {
                            Button("Start Chatting") {
                                showingNewConversation = true
                            }
                            .buttonStyle(.borderedProminent)
                            .padding(.top, 8)
                        }
                    }
                    .padding()
                } else {
                    // Conversation list
                    List {
                        ForEach(viewModel.displayedConversations) { conversation in
                            NavigationLink(destination: ChatView(conversation: conversation)) {
                                ConversationRowView(
                                    conversation: conversation,
                                    title: viewModel.getConversationDisplayTitle(conversation),
                                    subtitle: viewModel.getConversationDisplaySubtitle(conversation)
                                )
                            }
                            .swipeActions(edge: .trailing) {
                                Button("Delete", role: .destructive) {
                                    Task {
                                        await viewModel.deleteConversation(conversation)
                                    }
                                }
                            }
                        }
                        
                        // Load more indicator
                        if viewModel.displayedConversations.count >= AppConfig.conversationPageSize {
                            HStack {
                                Spacer()
                                ProgressView()
                                    .scaleEffect(0.8)
                                Spacer()
                            }
                            .listRowSeparator(.hidden)
                            .onAppear {
                                // Implement load more if needed
                            }
                        }
                    }
                    .listStyle(.plain)
                    .refreshable {
                        await viewModel.refreshConversations()
                    }
                }
            }
            .navigationTitle("Chats")
            .searchable(text: $viewModel.searchText, prompt: "Search conversations")
            .onChange(of: viewModel.searchText) { oldValue, newValue in
                viewModel.updateFilteredConversations()
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        showingProfile = true
                    }) {
                        Image(systemName: "person.circle")
                            .font(.title2)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingNewConversation = true
                    }) {
                        Image(systemName: "square.and.pencil")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingNewConversation) {
                NewConversationView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingProfile) {
                ProfileView()
            }
            .errorAlert(errorHandler: viewModel.errorHandler)
            .task {
                await viewModel.loadConversations()
            }
        }
    }
}

// MARK: - New Conversation View
struct NewConversationView: View {
    @ObservedObject var viewModel: ConversationListViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var selectedUsers: Set<User> = []
    @State private var conversationTitle = ""
    @State private var isCreating = false
    
    private var filteredUsers: [User] {
        if searchText.isEmpty {
            return viewModel.availableUsers
        } else {
            return viewModel.availableUsers.filter { user in
                user.username.lowercased().contains(searchText.lowercased()) ||
                user.email.lowercased().contains(searchText.lowercased())
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                if selectedUsers.count > 1 {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Group Name (Optional)")
                            .font(.headline)
                        
                        TextField("Enter group name", text: $conversationTitle)
                            .textFieldStyle(.roundedBorder)
                    }
                    .padding(.horizontal)
                }
                
                List {
                    ForEach(filteredUsers, id: \.id) { user in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(user.username)
                                    .font(.headline)
                                
                                Text(user.email)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            if selectedUsers.contains(user) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.blue)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedUsers.contains(user) {
                                selectedUsers.remove(user)
                            } else {
                                selectedUsers.insert(user)
                            }
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search users")
            }
            .navigationTitle("New Conversation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        Task {
                            await createConversation()
                        }
                    }
                    .disabled(selectedUsers.isEmpty || isCreating)
                }
            }
            .task {
                await viewModel.loadAvailableUsers()
            }
        }
    }
    
    private func createConversation() async {
        isCreating = true
        
        if selectedUsers.count == 1, let user = selectedUsers.first {
            _ = await viewModel.createConversation(with: user)
        } else {
            let users = Array(selectedUsers)
            let title = conversationTitle.isEmpty ? nil : conversationTitle
            _ = await viewModel.createGroupConversation(with: users, title: title ?? "")
        }
        
        isCreating = false
        dismiss()
    }
}

// MARK: - Profile View
struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingSignOutAlert = false
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(authViewModel.userDisplayName)
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text(authViewModel.userEmail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }
                
                Section("Settings") {
                    Label("Notifications", systemImage: "bell")
                    Label("Privacy", systemImage: "lock")
                    Label("About", systemImage: "info.circle")
                }
                
                Section {
                    Button("Sign Out") {
                        showingSignOutAlert = true
                    }
                    .foregroundStyle(.red)
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Sign Out", isPresented: $showingSignOutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    Task {
                        await authViewModel.signOut()
                        dismiss()
                    }
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
        }
    }
}

#Preview {
    ConversationListView()
        .environmentObject(AuthViewModel())
}
