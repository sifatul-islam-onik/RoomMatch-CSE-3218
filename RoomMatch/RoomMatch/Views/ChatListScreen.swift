import SwiftUI

struct ChatListScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = ChatListViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading && viewModel.conversations.isEmpty {
                    ProgressView("Loading messages...")
                } else if viewModel.conversations.isEmpty {
                    ContentUnavailableView(
                        "No Conversations",
                        systemImage: "message.badge.slash",
                        description: Text("Find a roommate on the Map to start chatting!")
                    )
                } else {
                    List(viewModel.conversations) { conversation in
                        let otherUserId = conversation.otherUserId(currentId: authViewModel.currentUser?.id ?? "")
                        let otherUserName = conversation.otherUserName(currentId: authViewModel.currentUser?.id ?? "")
                        
                        NavigationLink(destination: ChatScreen(
                            otherUser: nil, // We'll fetch if needed, or pass minimal info
                            otherUserId: otherUserId,
                            otherUserName: otherUserName
                        )) {
                            ConversationRowView(conversation: conversation, currentUserId: authViewModel.currentUser?.id ?? "")
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Messages")
            .onAppear {
                if let user = authViewModel.currentUser {
                    viewModel.loadConversations(currentUserId: user.id)
                }
            }
            .onDisappear {
                viewModel.stopListening()
            }
        }
    }
}

struct ConversationRowView: View {
    let conversation: Conversation
    let currentUserId: String

    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [.indigo, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .frame(width: 50, height: 50)
                
                Text(conversation.otherUserName(currentId: currentUserId).prefix(1).uppercased())
                    .font(.headline)
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(conversation.otherUserName(currentId: currentUserId))
                        .font(.headline)
                    
                    Spacer()
                    
                    Text(formatDate(conversation.lastMessageTimestamp))
                        .font(.caption2)
                        .foregroundColor(conversation.unreadCount(for: currentUserId) > 0 ? .indigo : .secondary)
                        .fontWeight(conversation.unreadCount(for: currentUserId) > 0 ? .bold : .regular)
                }
                
                HStack {
                    Text(conversation.lastMessage)
                        .font(.subheadline)
                        .foregroundColor(conversation.unreadCount(for: currentUserId) > 0 ? .primary : .secondary)
                        .fontWeight(conversation.unreadCount(for: currentUserId) > 0 ? .semibold : .regular)
                        .lineLimit(1)
                    
                    if conversation.unreadCount(for: currentUserId) > 0 {
                        Spacer()
                        Text("\(conversation.unreadCount(for: currentUserId))")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Circle().fill(Color.red))
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
    
    // Simple date formatter
    private func formatDate(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return date.formatted(date: .omitted, time: .shortened)
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            return date.formatted(date: .abbreviated, time: .omitted)
        }
    }
}
