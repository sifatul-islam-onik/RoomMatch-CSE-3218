import Foundation

/// Decides which rooms are shown on the Explore map.
struct RoomFilter {
    /// Top of the price slider. At this value there is no upper limit.
    static let priceLimit: Double = 20000

    // Chosen in the filter sheet. nil means "any".
    var minPrice: Double = 0
    var maxPrice: Double = RoomFilter.priceLimit
    var type: RoomType?
    var tenant: TenantType?
    var onlySmallAdvance = false

    /// Only rooms whose owner has this gender are shown. nil shows every room.
    var userGender: String?
    /// This user's own rooms are always shown, so they can be managed.
    var currentUserId: String?
    var blockedUserIds: Set<String> = []

    func matches(_ room: Room, now: Date = Date()) -> Bool {
        if let currentUserId, room.ownerId == currentUserId { return true }
        guard !blockedUserIds.contains(room.ownerId) else { return false }
        guard room.isListed(now: now) else { return false }
        guard room.price >= minPrice else { return false }
        guard room.price <= maxPrice || maxPrice >= Self.priceLimit else { return false }
        if let type, room.type != type { return false }
        if let tenant, !room.welcomes.contains(tenant) { return false }
        if onlySmallAdvance {
            guard let months = room.advanceMonths, months <= 1 else { return false }
        }
        // Legacy rooms without ownerGender default to Male (see Room.from)
        return userGender == nil || room.ownerGender == userGender
    }

    /// Clears what was chosen in the filter sheet. The rest is not optional, so it stays.
    mutating func reset() {
        self = RoomFilter(userGender: userGender, currentUserId: currentUserId, blockedUserIds: blockedUserIds)
    }
}
