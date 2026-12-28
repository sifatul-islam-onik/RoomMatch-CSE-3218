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

    @Published var type: RoomType?
    @Published var welcomes: [TenantType] = []
    @Published var gateClosing: GateClosing?
    @Published var guests: GuestRule?
    @Published var monthlyBills = ""
    @Published var advanceMonths: Int?

    /// The room being edited, or nil when posting a new one.
    let editingRoom: Room?

    init(room: Room? = nil) {
        editingRoom = room
        if let room {
            title = room.title
            price = Self.text(for: room.price)
            description = room.description
            selectedCoordinate = room.coordinate
            type = room.type
            welcomes = room.welcomes
            gateClosing = room.gateClosing
            guests = room.guests
            monthlyBills = room.monthlyBills.map { Self.text(for: $0) } ?? ""
            advanceMonths = room.advanceMonths
        }
    }

    private static func text(for amount: Double) -> String {
        amount.rounded() == amount ? String(format: "%.0f", amount) : String(amount)
    }

    /// What still has to be filled in before the room can be saved, or nil when it is ready.
    var missingInfo: String? {
        if selectedCoordinate == nil { return "Pin the room on the map." }
        if title.isEmpty { return "Enter the room's address." }
        if (Double(price) ?? -1) < 0 { return "Enter the monthly rent as a number." }
        if type == nil { return "Choose whether this is a seat, a room or a flat." }
        if advanceMonths == nil { return "Choose how much advance you ask for." }
        if !monthlyBills.isEmpty && (Double(monthlyBills) ?? -1) < 0 { return "Enter the monthly bills as a number." }
        return nil
    }

    var isValid: Bool { missingInfo == nil }

    func toggle(_ tenant: TenantType) {
        if welcomes.contains(tenant) {
            welcomes.removeAll { $0 == tenant }
        } else {
            welcomes.append(tenant)
        }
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
            roomImageFileId: roomImageFileId,
            type: type,
            welcomes: welcomes,
            gateClosing: gateClosing,
            guests: guests,
            monthlyBills: Double(monthlyBills),
            advanceMonths: advanceMonths,
            isAvailable: editingRoom?.isAvailable ?? true,
            confirmedAt: Date()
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
        type = nil
        welcomes = []
        gateClosing = nil
        guests = nil
        monthlyBills = ""
        advanceMonths = nil
    }
}
