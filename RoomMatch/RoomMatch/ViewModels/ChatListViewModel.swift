import Foundation
import Combine
import FirebaseFirestore

@MainActor
final class ChatListViewModel: ObservableObject {
    @Published var conversations: [Conversation] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var listener: ListenerRegistration?

    func loadConversations(currentUserId: String) {
        isLoading = true
        errorMessage = nil
        
        listener?.remove()
        listener = FirebaseService.shared.listenToConversations(userId: currentUserId) { [weak self] convos in
            Task { @MainActor in
                self?.conversations = convos
                self?.isLoading = false
            }
        }
    }
    
    func stopListening() {
        listener?.remove()
    }
    
    deinit {
        listener?.remove()
    }
}
