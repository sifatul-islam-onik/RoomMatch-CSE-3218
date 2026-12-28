import Foundation
import Combine
import MapKit
import UIKit

@MainActor
final class AddRoomViewModel: ObservableObject {
    @Published var title = ""
    @Published var price = ""
    @Published var description = ""
    @Published var selectedCoordinate: CLLocationCoordinate2D?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var didSave = false
    @Published var selectedImage: UIImage?

    /// The room being edited, or nil when posting a new one.
    let editingRoom: Room?

    init(room: Room? = nil) {
        editingRoom = room
        if let room {
            title = room.title
            price = room.price.rounded() == room.price ? String(format: "%.0f", room.price) : String(room.price)
            description = room.description
            selectedCoordinate = room.coordinate
        }
    }

    var isValid: Bool {
        !title.isEmpty && !price.isEmpty && selectedCoordinate != nil && (Double(price) ?? -1) >= 0
    }

    func saveRoom(ownerId: String, ownerName: String, ownerGender: String) async {
        guard let coordinate = selectedCoordinate, let priceVal = Double(price) else { return }
        isLoading = true
        errorMessage = nil

        // Keep the current photo unless a new one was picked
        var roomImageUrl = editingRoom?.roomImageUrl
        var roomImageFileId = editingRoom?.roomImageFileId
        if let image = selectedImage {
            do {
                let result = try await ImageKitService.shared.uploadImage(image: image)
                roomImageUrl = result.url
                roomImageFileId = result.fileId
            } catch {
                errorMessage = "Failed to upload room image: \(error.localizedDescription)"
                isLoading = false
                return
            }
        }

        let room = Room(
            id: editingRoom?.id ?? UUID().uuidString,
            title: title,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            price: priceVal,
            description: description,
            ownerId: ownerId,
            ownerName: ownerName,
            ownerGender: ownerGender,
            createdAt: editingRoom?.createdAt ?? Date(),
            roomImageUrl: roomImageUrl,
            roomImageFileId: roomImageFileId
        )

        do {
            try await FirebaseService.shared.saveRoom(room)
            // Remove the replaced photo in the background
            if let oldFileId = editingRoom?.roomImageFileId, oldFileId != roomImageFileId {
                Task { try? await ImageKitService.shared.deleteImage(fileId: oldFileId) }
            }
            if editingRoom == nil { reset() }
            didSave = true
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
    
    func reset() {
        title = ""
        price = ""
        description = ""
        selectedCoordinate = nil
        selectedImage = nil
        errorMessage = nil
    }
}
