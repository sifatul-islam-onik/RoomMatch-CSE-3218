import Foundation

/// What is being offered.
enum RoomType: String, Codable, CaseIterable {
    case seat = "Seat"
    case room = "Room"
    case flat = "Flat"
}

/// Who the owner is willing to rent to.
enum TenantType: String, Codable, CaseIterable {
    case students = "Students"
    case jobHolders = "Job holders"
    case families = "Families"
}

/// When the building's gate is locked for the night.
enum GateClosing: String, Codable, CaseIterable {
    case never = "Never"
    case ninePM = "9 PM"
    case tenPM = "10 PM"
    case elevenPM = "11 PM"
    case midnight = "12 AM"
}

enum GuestRule: String, Codable, CaseIterable {
    case allowed = "Allowed"
    case daytimeOnly = "Daytime only"
    case notAllowed = "Not allowed"
}

extension Double {
    /// The amount in whole taka, such as "৳12,000".
    var taka: String {
        "৳" + formatted(.number.precision(.fractionLength(0)))
    }
}
