import Foundation

/// Decides which rooms are shown on the Explore map.
struct RoomFilter {
    /// Top of the price slider. At this value there is no upper limit.
    static let priceLimit: Double = 20000

    var minPrice: Double = 0
    var maxPrice: Double = RoomFilter.priceLimit
    /// Only rooms whose owner has this gender are shown. nil shows every room.
    var userGender: String?

    func matches(_ room: Room) -> Bool {
        guard room.price >= minPrice else { return false }
        guard room.price <= maxPrice || maxPrice >= Self.priceLimit else { return false }
        // Legacy rooms without ownerGender default to Male (see Room.from)
        return userGender == nil || room.ownerGender == userGender
    }

    /// Clears what the user chose in the filter sheet. The gender rule is not optional, so it stays.
    mutating func reset() {
        minPrice = 0
        maxPrice = Self.priceLimit
    }
}
