import Foundation
import Combine
import MapKit

@MainActor
final class AddRoomViewModel: ObservableObject {
    @Published var title = ""
    @Published var price = ""
    @Published var description = ""
    @Published var selectedCoordinate: CLLocationCoordinate2D?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var didSave = false

    var isValid: Bool {
        !title.isEmpty && !price.isEmpty && selectedCoordinate != nil && Double(price) != nil
    }

    func saveRoom(ownerId: String, ownerName: String, ownerGender: String) async {
        guard let coordinate = selectedCoordinate, let priceVal = Double(price) else { return }
        isLoading = true
        errorMessage = nil

        let room = Room(
            title: title,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            price: priceVal,
            description: description,
            ownerId: ownerId,
            ownerName: ownerName,
            ownerGender: ownerGender
        )

        do {
            try await FirebaseService.shared.saveRoom(room)
            didSave = true
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
