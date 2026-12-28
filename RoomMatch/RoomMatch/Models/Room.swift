import Foundation
import CoreLocation

struct Room: Identifiable, Codable, Equatable {
    /// A listing is hidden from other people once it has gone this long without being confirmed.
    static let daysListed = 30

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

    // Details the owner may leave out. nil (or empty) means "not stated".
    var type: RoomType?
    var welcomes: [TenantType]
    var gateClosing: GateClosing?
    var guests: GuestRule?
    /// Estimated monthly bills on top of the rent. 0 means they are included.
    var monthlyBills: Double?
    var advanceMonths: Int?

    /// False once the owner marks the room as taken.
    var isAvailable: Bool
    /// When the owner last said the room is still available.
    var confirmedAt: Date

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
        roomImageFileId: String? = nil,
        type: RoomType? = nil,
        welcomes: [TenantType] = [],
        gateClosing: GateClosing? = nil,
        guests: GuestRule? = nil,
        monthlyBills: Double? = nil,
        advanceMonths: Int? = nil,
        isAvailable: Bool = true,
        confirmedAt: Date? = nil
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
        self.type = type
        self.welcomes = welcomes
        self.gateClosing = gateClosing
        self.guests = guests
        self.monthlyBills = monthlyBills
        self.advanceMonths = advanceMonths
        self.isAvailable = isAvailable
        self.confirmedAt = confirmedAt ?? createdAt
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    // MARK: - Cost

    /// First month's rent and bills plus the advance, or nil when the advance is not stated.
    var moveInCost: Double? {
        guard let advanceMonths else { return nil }
        return price + (monthlyBills ?? 0) + price * Double(advanceMonths)
    }

    /// The rent control law generally limits the advance to one month's rent.
    var asksForLargeAdvance: Bool {
        (advanceMonths ?? 0) > 1
    }

    // MARK: - Availability

    /// Days until the listing is hidden unless the owner confirms it. 0 once it has expired.
    func daysLeft(now: Date = Date()) -> Int {
        let daysPassed = Int(now.timeIntervalSince(confirmedAt) / 86_400)
        return min(max(Self.daysListed - daysPassed, 0), Self.daysListed)
    }

    /// Whether people other than the owner should see this room.
    func isListed(now: Date = Date()) -> Bool {
        isAvailable && daysLeft(now: now) > 0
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
            "createdAt": createdAt.timeIntervalSince1970,
            "welcomes": welcomes.map { $0.rawValue },
            "isAvailable": isAvailable,
            "confirmedAt": confirmedAt.timeIntervalSince1970
        ]
        if let roomImageUrl = roomImageUrl {
            dict["roomImageUrl"] = roomImageUrl
        }
        if let roomImageFileId = roomImageFileId {
            dict["roomImageFileId"] = roomImageFileId
        }
        if let type { dict["type"] = type.rawValue }
        if let gateClosing { dict["gateClosing"] = gateClosing.rawValue }
        if let guests { dict["guests"] = guests.rawValue }
        if let monthlyBills { dict["monthlyBills"] = monthlyBills }
        if let advanceMonths { dict["advanceMonths"] = advanceMonths }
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
        let type = dict["type"] as? String
        let welcomes = dict["welcomes"] as? [String] ?? []
        let gateClosing = dict["gateClosing"] as? String
        let guests = dict["guests"] as? String
        // Older rooms were never confirmed, so they count from when they were posted
        let confirmedAt = dict["confirmedAt"] as? Double ?? timestamp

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
            roomImageFileId: dict["roomImageFileId"] as? String,
            type: RoomType(rawValue: type ?? ""),
            welcomes: welcomes.compactMap { TenantType(rawValue: $0) },
            gateClosing: GateClosing(rawValue: gateClosing ?? ""),
            guests: GuestRule(rawValue: guests ?? ""),
            monthlyBills: dict["monthlyBills"] as? Double,
            advanceMonths: dict["advanceMonths"] as? Int,
            isAvailable: dict["isAvailable"] as? Bool ?? true,
            confirmedAt: Date(timeIntervalSince1970: confirmedAt)
        )
    }
}
