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
            matches = MatchingService.match(
                currentUser: user,
                candidates: allUsers,
                matchingCenter: LocationManager.shared.searchCenter
            )
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
