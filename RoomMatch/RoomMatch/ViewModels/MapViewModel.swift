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
    @Published var minPrice: Double = 0
    @Published var maxPrice: Double = 5000
    @Published var showFilterSheet = false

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
                self?.applyFilters()
            }
        }
    }

    func applyFilters() {
        filteredRooms = rooms.filter { $0.price >= minPrice && $0.price <= maxPrice }
    }

    func deleteRoom(_ room: Room) async {
        do {
            try await FirebaseService.shared.deleteRoom(roomId: room.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
