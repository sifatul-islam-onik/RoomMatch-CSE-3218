import Foundation
import MapKit
import Combine
import FirebaseFirestore

@MainActor
final class MapViewModel: ObservableObject {
    @Published var rooms: [Room] = []
    @Published var filteredRooms: [Room] = []
    @Published var selectedRoom: Room?
    @Published var isLoading = false
    @Published var errorMessage: String?

    // Filter fields
    @Published var minPrice: Double = 0
    @Published var maxPrice: Double = 20000

    @Published var showFilterSheet = false
    
    var userGender: String?

    private var listener: ListenerRegistration?

    init() {
        startListening()
    }

    deinit {
        listener?.remove()
    }

    func startListening() {
        listener = FirebaseService.shared.listenToRooms { [weak self] rooms in
            Task { @MainActor in
                self?.rooms = rooms
                self?.applyFilters(userGender: self?.userGender)
            }
        }
    }

    func applyFilters(userGender: String? = nil) {
        // Filter by price AND gender
        filteredRooms = rooms.filter { room in
            let priceMatch = room.price >= minPrice && room.price <= maxPrice
            
            if let userGender = userGender {
                // Only show rooms where owner gender matches user gender
                // Legacy rooms without ownerGender will default to Male (as seen in Room.from)
                return priceMatch && room.ownerGender == userGender
            }
            
            return priceMatch
        }
    }

    func resetFilters(userGender: String? = nil) {
        minPrice = 0
        maxPrice = 20000
        applyFilters(userGender: userGender)
    }

    func deleteRoom(_ room: Room) async {
        do {
            try await FirebaseService.shared.deleteRoom(roomId: room.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
