import Foundation
import CoreLocation

struct Room: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var latitude: Double
    var longitude: Double
    var price: Double
    var description: String
    var ownerId: String
    var ownerName: String
    var ownerGender: String
    var createdAt: Date
    var roomImageUrl: String?
    var roomImageFileId: String?

    init(
        id: String = UUID().uuidString,
        title: String = "",
        latitude: Double = 0,
        longitude: Double = 0,
        price: Double = 0,
        description: String = "",
        ownerId: String = "",
        ownerName: String = "",
        ownerGender: String = "Male",
        createdAt: Date = Date(),
        roomImageUrl: String? = nil,
        roomImageFileId: String? = nil
    ) {
        self.id = id
        self.title = title
        self.latitude = latitude
        self.longitude = longitude
        self.price = price
        self.description = description
        self.ownerId = ownerId
        self.ownerName = ownerName
        self.ownerGender = ownerGender
        self.createdAt = createdAt
        self.roomImageUrl = roomImageUrl
        self.roomImageFileId = roomImageFileId
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var dictionary: [String: Any] {
        var dict: [String: Any] = [
            "id": id,
            "title": title,
            "latitude": latitude,
            "longitude": longitude,
            "price": price,
            "description": description,
            "ownerId": ownerId,
            "ownerName": ownerName,
            "ownerGender": ownerGender,
            "createdAt": createdAt.timeIntervalSince1970
        ]
        if let roomImageUrl = roomImageUrl {
            dict["roomImageUrl"] = roomImageUrl
        }
        if let roomImageFileId = roomImageFileId {
            dict["roomImageFileId"] = roomImageFileId
        }
        return dict
    }

    static func from(_ dict: [String: Any]) -> Room? {
        guard
            let id = dict["id"] as? String,
            let title = dict["title"] as? String,
            let latitude = dict["latitude"] as? Double,
            let longitude = dict["longitude"] as? Double,
            let price = dict["price"] as? Double,
            let description = dict["description"] as? String,
            let ownerId = dict["ownerId"] as? String
        else { return nil }

        let timestamp = dict["createdAt"] as? Double ?? Date().timeIntervalSince1970

        return Room(
            id: id,
            title: title,
            latitude: latitude,
            longitude: longitude,
            price: price,
            description: description,
            ownerId: ownerId,
            ownerName: dict["ownerName"] as? String ?? "Unknown",
            ownerGender: dict["ownerGender"] as? String ?? "Male",
            createdAt: Date(timeIntervalSince1970: timestamp),
            roomImageUrl: dict["roomImageUrl"] as? String,
            roomImageFileId: dict["roomImageFileId"] as? String
        )
    }

    static func == (lhs: Room, rhs: Room) -> Bool {
        lhs.id == rhs.id
    }
}
