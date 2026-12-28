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

    @Published var filter = RoomFilter()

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
        filteredRooms = rooms.filter { filter.matches($0) }
    }

    func resetFilters() {
        filter.reset()
        applyFilters()
    }

    func setAvailability(_ room: Room, isAvailable: Bool) async {
        do {
            try await FirebaseService.shared.setAvailability(roomId: room.id, isAvailable: isAvailable)
        } catch {
            errorMessage = error.localizedDescription
        }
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
