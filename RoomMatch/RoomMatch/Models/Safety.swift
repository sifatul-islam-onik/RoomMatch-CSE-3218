import Foundation

struct BlockedUser: Identifiable, Equatable {
    let id: String
    /// Kept so the person can be recognised in the blocked list.
    let name: String

    static func from(_ dict: [String: Any]) -> BlockedUser? {
        guard let id = dict["id"] as? String else { return nil }
        return BlockedUser(id: id, name: dict["name"] as? String ?? "Unknown")
    }
}

enum ReportReason: String, CaseIterable {
    case moneyBeforeVisit = "Asked for money before a visit"
    case fakeListing = "Fake or misleading listing"
    case harassment = "Harassment or threats"
    case impersonation = "Pretending to be someone else"
    case other = "Something else"
}

struct UserReport {
    static let maxDetailsLength = 1000

    var id: String = UUID().uuidString
    var reporterId: String
    var reportedUserId: String
    /// Set when a room was reported rather than just the person.
    var roomId: String?
    var reason: ReportReason
    var details: String
    var createdAt = Date()

    var dictionary: [String: Any] {
        var dict: [String: Any] = [
            "id": id,
            "reporterId": reporterId,
            "reportedUserId": reportedUserId,
            "reason": reason.rawValue,
            "details": String(details.prefix(Self.maxDetailsLength)),
            "createdAt": createdAt.timeIntervalSince1970
        ]
        if let roomId { dict["roomId"] = roomId }
        return dict
    }
}

enum PaymentCheck {
    private static let phrases = [
        "bkash", "nagad", "বিকাশ", "নগদ", "অগ্রিম",
        "send money", "advance payment", "advance money", "pay advance", "pay the advance",
        "booking money", "security deposit"
    ]

    /// Whether a message seems to be about sending money, so a reminder can be shown with it.
    static func mentionsPayment(_ text: String) -> Bool {
        let text = text.lowercased()
        return phrases.contains { text.contains($0) }
    }
}
