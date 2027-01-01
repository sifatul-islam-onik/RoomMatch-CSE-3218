import SwiftUI

struct ChatScreen: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = ChatViewModel()
    @ObservedObject var blockStore = BlockStore.shared

    var otherUser: AppUser?
    var otherUserId: String
    var otherUserName: String
    var otherUserProfileImageUrl: String? = nil

    var body: some View {
        VStack(spacing: 0) {
            VisitFirstBanner()

            // Messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(viewModel.messages) { message in
                            let isMine = message.senderId == authViewModel.currentUser?.id
                            VStack(spacing: 4) {
                                MessageBubble(message: message, isFromCurrentUser: isMine)
                                if !isMine && PaymentCheck.mentionsPayment(message.text) {
                                    PaymentCaution()
                                }
                            }
                            .id(message.id)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .onChange(of: viewModel.messages.count) { _ in
                    if let last = viewModel.messages.last {
                        withAnimation {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }

            Divider()

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
            }

            if blockStore.isBlocked(otherUserId) {
                Text("You blocked \(otherUserName). Unblock them from the menu above to send a message.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(16)
            } else {
                inputBar
            }
        }
        .navigationTitle(otherUserName)
        .navigationBarTitleDisplayMode(.inline)
        .safetyActions(userId: otherUserId, userName: otherUserName)
        .onAppear {
            if let uid = authViewModel.currentUser?.id {
                viewModel.startChat(
                    currentUserId: uid,
                    otherUserId: otherUserId,
                    otherUserName: otherUserName,
                    senderProfileImageUrl: authViewModel.currentUser?.profileImageUrl,
                    otherUserProfileImageUrl: otherUserProfileImageUrl
                )
            }
        }
        .onDisappear {
            viewModel.stopListening()
        }
    }

    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("Message...", text: $viewModel.newMessageText, axis: .vertical)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.systemGray6))
                .cornerRadius(22)
                .lineLimit(5)

            Button {
                Task {
                    guard let user = authViewModel.currentUser else { return }
                    await viewModel.sendMessage(senderId: user.id, senderName: user.name)
                }
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(viewModel.newMessageText.isEmpty ? .gray : .indigo)
            }
            .disabled(viewModel.newMessageText.isEmpty)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
    }
}

struct MessageBubble: View {
    let message: Message
    let isFromCurrentUser: Bool

    var body: some View {
        HStack {
            if isFromCurrentUser { Spacer() }

            VStack(alignment: isFromCurrentUser ? .trailing : .leading, spacing: 2) {
                Text(message.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(isFromCurrentUser ? Color.indigo : Color(.systemGray5))
                    .foregroundColor(isFromCurrentUser ? .white : .primary)
                    .cornerRadius(18)
                    .cornerRadius(isFromCurrentUser ? 4 : 18, corners: isFromCurrentUser ? .bottomRight : .bottomLeft)

                Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)
            }

            if !isFromCurrentUser { Spacer() }
        }
    }
}

// Corner radius helper
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}
