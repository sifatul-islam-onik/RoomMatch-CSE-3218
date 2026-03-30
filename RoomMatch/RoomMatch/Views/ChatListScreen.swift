import SwiftUI

struct ChatListScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = ChatListViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    ProgressView("Loading messages...")
                } else if viewModel.conversations.isEmpty {
                    ContentUnavailableView(
                        "No Conversations",
                        systemImage: "message.badge.slash",
                        description: Text("Find a roommate on the Map to start chatting!")
                    )
                } else {
                    List(viewModel.conversations) { user in
                        NavigationLink(destination: ChatScreen(
                            otherUser: user,
                            otherUserId: user.id,
                            otherUserName: user.name
                        )) {
                            ConversationRowView(user: user)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Messages")
            .task {
                if let user = authViewModel.currentUser {
                    await viewModel.loadConversations(currentUserId: user.id)
                }
            }
            .refreshable {
                if let user = authViewModel.currentUser {
                    await viewModel.loadConversations(currentUserId: user.id)
                }
            }
        }
    }
}

struct ConversationRowView: View {
    let user: AppUser

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 50, height: 50)
                Text(user.name.prefix(1).uppercased())
                    .font(.headline)
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(user.name)
                    .font(.headline)
                Text("Tap to start chatting")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
    }
}
