import Foundation
import Combine

@MainActor
final class ChatListViewModel: ObservableObject {
    @Published var conversations: [AppUser] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func loadConversations(currentUserId: String) async {
        isLoading = true
        errorMessage = nil
        do {
            // For now, fetch all users as potential conversations.
            // In a real app, this would fetch from a 'recent_chats' collection.
            let allUsers = try await FirebaseService.shared.fetchAllUsers()
            self.conversations = allUsers.filter { $0.id != currentUserId }
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
