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

    /// Top of the price slider. At this value there is no upper limit.
    static let priceLimit: Double = 20000

    // Filter fields
    @Published var minPrice: Double = 0
    @Published var maxPrice: Double = MapViewModel.priceLimit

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
                self?.applyFilters()
            }
        }
    }

    func applyFilters() {
        // Filter by price AND gender
        filteredRooms = rooms.filter { room in
            let priceMatch = room.price >= minPrice && (room.price <= maxPrice || maxPrice >= Self.priceLimit)
            
            if let userGender = userGender {
                // Only show rooms where owner gender matches user gender
                // Legacy rooms without ownerGender will default to Male (as seen in Room.from)
                return priceMatch && room.ownerGender == userGender
            }
            
            return priceMatch
        }
    }

    func resetFilters() {
        minPrice = 0
        maxPrice = Self.priceLimit
        applyFilters()
    }

    func deleteRoom(_ room: Room) async {
        do {
            try await FirebaseService.shared.deleteRoom(roomId: room.id)
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        if let fileId = room.roomImageFileId {
            try? await ImageKitService.shared.deleteImage(fileId: fileId)
        }
    }
}
