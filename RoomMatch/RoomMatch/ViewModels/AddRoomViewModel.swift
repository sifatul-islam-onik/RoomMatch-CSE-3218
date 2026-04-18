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

    var isValid: Bool {
        !title.isEmpty && !price.isEmpty && selectedCoordinate != nil && Double(price) != nil
    }

    func saveRoom(ownerId: String, ownerName: String, ownerGender: String) async {
        guard let coordinate = selectedCoordinate, let priceVal = Double(price) else { return }
        isLoading = true
        errorMessage = nil

        var roomImageUrl: String? = nil
        var roomImageFileId: String? = nil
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
            title: title,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            price: priceVal,
            description: description,
            ownerId: ownerId,
            ownerName: ownerName,
            ownerGender: ownerGender,
            roomImageUrl: roomImageUrl,
            roomImageFileId: roomImageFileId
        )

        do {
            try await FirebaseService.shared.saveRoom(room)
            reset()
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
