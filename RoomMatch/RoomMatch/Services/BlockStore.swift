import Foundation
import Combine
import FirebaseFirestore

/// The people the signed-in user has blocked, kept up to date while they are signed in.
@MainActor
final class BlockStore: ObservableObject {
    static let shared = BlockStore()

    @Published private(set) var blockedUsers: [BlockedUser] = []

    private var ownerId: String?
    private var listener: ListenerRegistration?

    private init() {}

    var ids: Set<String> { Set(blockedUsers.map { $0.id }) }

    func isBlocked(_ userId: String) -> Bool {
        blockedUsers.contains { $0.id == userId }
    }

    func start(userId: String) {
        guard ownerId != userId else { return }
        stop()
        ownerId = userId
        listener = FirebaseService.shared.listenToBlockedUsers(of: userId) { [weak self] users in
            Task { @MainActor in
                // Ignore a late update from an account that has since signed out
                guard let self, self.ownerId == userId else { return }
                self.blockedUsers = users.sorted { $0.name < $1.name }
            }
        }
    }

    func stop() {
        listener?.remove()
        listener = nil
        ownerId = nil
        blockedUsers = []
    }

    func block(userId: String, name: String) async throws {
        guard let ownerId else { throw URLError(.userAuthenticationRequired) }
        try await FirebaseService.shared.blockUser(userId, name: name, by: ownerId)
    }

    func unblock(userId: String) async throws {
        guard let ownerId else { throw URLError(.userAuthenticationRequired) }
        try await FirebaseService.shared.unblockUser(userId, by: ownerId)
    }
}
