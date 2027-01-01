import Foundation
import Combine

@MainActor
final class MatchViewModel: ObservableObject {
    @Published var matches: [MatchedUser] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func loadMatches(for user: AppUser) async {
        isLoading = true
        do {
            let allUsers = try await FirebaseService.shared.fetchAllUsers()
            let allRooms = try await FirebaseService.shared.fetchRooms()
            
            matches = MatchingService.match(
                currentUser: user,
                candidates: allUsers.filter { !BlockStore.shared.isBlocked($0.id) },
                allRooms: allRooms,
                matchingCenter: LocationManager.shared.searchCenter
            )
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
