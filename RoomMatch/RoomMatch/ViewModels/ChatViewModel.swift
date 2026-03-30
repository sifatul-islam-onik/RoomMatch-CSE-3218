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

    func startChat(currentUserId: String, otherUserId: String) {
        chatId = FirebaseService.shared.chatId(userA: currentUserId, userB: otherUserId)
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
            try await FirebaseService.shared.sendMessage(message, chatId: chatId)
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
