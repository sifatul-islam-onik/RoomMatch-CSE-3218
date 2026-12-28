import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var newMessageText = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var listener: ListenerRegistration?
    private var chatId: String = ""
    private var otherUserId: String = ""
    private var otherUserName: String = ""
    private var senderProfileImageUrl: String? = nil
    private var otherUserProfileImageUrl: String? = nil

    func startChat(currentUserId: String, otherUserId: String, otherUserName: String,
                    senderProfileImageUrl: String? = nil, otherUserProfileImageUrl: String? = nil) {
        self.otherUserId = otherUserId
        self.otherUserName = otherUserName
        self.senderProfileImageUrl = senderProfileImageUrl
        self.otherUserProfileImageUrl = otherUserProfileImageUrl
        chatId = FirebaseService.shared.chatId(userA: currentUserId, userB: otherUserId)
        
        // Reset unread count for current user
        Task {
            await FirebaseService.shared.markAsRead(chatId: chatId, userId: currentUserId)
        }
        
        listener?.remove()
        listener = FirebaseService.shared.listenToMessages(chatId: chatId) { [weak self] msgs in
            Task { @MainActor in
                self?.receive(msgs, currentUserId: currentUserId)
            }
        }
    }

    private func receive(_ newMessages: [Message], currentUserId: String) {
        let previousLastId = messages.last?.id
        messages = newMessages

        // A message that arrives while the chat is open has been read
        if let last = newMessages.last, last.id != previousLastId, last.senderId != currentUserId {
            let chatId = self.chatId
            Task {
                await FirebaseService.shared.markAsRead(chatId: chatId, userId: currentUserId)
            }
        }
    }

    func sendMessage(senderId: String, senderName: String) async {
        let text = newMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        newMessageText = ""
        errorMessage = nil

        let message = Message(senderId: senderId, senderName: senderName, text: text)
        do {
            try await FirebaseService.shared.sendMessage(
                message, 
                chatId: chatId, 
                recipientId: otherUserId, 
                recipientName: otherUserName,
                senderProfileImageUrl: senderProfileImageUrl,
                recipientProfileImageUrl: otherUserProfileImageUrl
            )
        } catch {
            print("Send error: \(error)")
            errorMessage = "Message not sent. Please try again."
            // Give the text back unless something new was typed meanwhile
            if newMessageText.isEmpty { newMessageText = text }
        }
    }

    func stopListening() {
        listener?.remove()
    }

    deinit {
        listener?.remove()
    }
}
