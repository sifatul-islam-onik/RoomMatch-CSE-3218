import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var newMessageText = ""
    @Published var isLoading = false

    private var listener: ListenerRegistration?
    private(set) var chatId: String = ""
    private var otherUserId: String = ""
    private var otherUserName: String = ""

    func startChat(currentUserId: String, otherUserId: String, otherUserName: String) {
        self.otherUserId = otherUserId
        self.otherUserName = otherUserName
        chatId = FirebaseService.shared.chatId(userA: currentUserId, userB: otherUserId)
        
        // Reset unread count for current user
        Task {
            await FirebaseService.shared.markAsRead(chatId: chatId, userId: currentUserId)
        }
        
        listener = FirebaseService.shared.listenToMessages(chatId: chatId) { [weak self] msgs in
            Task { @MainActor in
                self?.messages = msgs
            }
        }
    }

    func sendMessage(senderId: String, senderName: String) async {
        let text = newMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        newMessageText = ""

        let message = Message(senderId: senderId, senderName: senderName, text: text)
        do {
            try await FirebaseService.shared.sendMessage(
                message, 
                chatId: chatId, 
                recipientId: otherUserId, 
                recipientName: otherUserName
            )
        } catch {
            print("Send error: \(error)")
        }
    }

    func stopListening() {
        listener?.remove()
    }

    deinit {
        listener?.remove()
    }
}
