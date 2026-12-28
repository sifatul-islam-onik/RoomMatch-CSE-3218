import CoreLocation
import Testing
@testable import RoomMatchCore

struct MatchingTests {
    private let pin = CLLocationCoordinate2D(latitude: 23.8103, longitude: 90.4125)

    /// A user the given distance north of the pin, or with no location when nil.
    private func user(
        _ id: String,
        gender: String = "Female",
        metres: Double? = 500,
        budget: Double = 0,
        sleep: SleepSchedule = .early,
        cleanliness: CleanlinessLevel = .medium,
        smoking: Bool = false,
        pets: Bool = false
    ) -> AppUser {
        AppUser(
            id: id,
            name: id,
            gender: gender,
            budget: budget,
            latitude: metres.map { pin.latitude + $0 / 111_000 } ?? 0,
            longitude: metres == nil ? 0 : pin.longitude,
            sleepSchedule: sleep,
            cleanliness: cleanliness,
            smoking: smoking,
            pets: pets
        )
    }

    private func match(_ me: AppUser, _ others: AppUser..., rooms: [Room] = []) -> [MatchedUser] {
        MatchingService.match(currentUser: me, candidates: others, allRooms: rooms, matchingCenter: pin)
    }

    private func points(_ label: String, _ me: AppUser, _ other: AppUser) -> Int? {
        match(me, other).first?.scoreBreakdown.first { $0.label == label }?.points
    }

    // MARK: - Who can match

    @Test func noPinMeansNoMatches() {
        let result = MatchingService.match(currentUser: user("me"), candidates: [user("a")])
        #expect(result.isEmpty)
    }

    @Test func leavesOutSelfOtherGenderAndUnreachablePeople() {
        let result = match(
            user("me"),
            user("me"),
            user("otherGender", gender: "Male"),
            user("tooFar", metres: 6000),
            user("noLocation", metres: nil),
            user("nearby")
        )
        #expect(result.map(\.id) == ["nearby"])
    }

    @Test func postedRoomCountsAsLocation() {
        let room = Room(latitude: pin.latitude, longitude: pin.longitude, ownerId: "a")
        let result = match(user("me"), user("a", metres: nil), rooms: [room])
        #expect(result.map(\.id) == ["a"])
    }

    @Test func takenAndExpiredRoomsDoNotCountAsLocation() {
        let taken = Room(latitude: pin.latitude, longitude: pin.longitude, ownerId: "a", isAvailable: false)
        let expired = Room(latitude: pin.latitude, longitude: pin.longitude, ownerId: "b", createdAt: .distantPast)
        let result = match(user("me"), user("a", metres: nil), user("b", metres: nil), rooms: [taken, expired])
        #expect(result.isEmpty)
    }

    // MARK: - Score

    @Test func identicalPeopleScore100WithBudgets() {
        let result = match(user("me", budget: 10000), user("a", budget: 10000))
        #expect(result.first?.score == 100)
        let maximums = result.first?.scoreBreakdown.map(\.maxPoints) ?? []
        #expect(maximums.reduce(0, +) == 100)
    }

    @Test func missingBudgetIsLeftOutAndNotPenalised() {
        for (mine, theirs) in [(0.0, 0.0), (10000.0, 0.0), (0.0, 10000.0)] {
            let me = user("me", budget: mine)
            let other = user("a", budget: theirs)
            #expect(match(me, other).first?.score == 100)
            #expect(points("Budget", me, other) == nil)
        }
    }

    @Test func oppositeHabitsOnlyScoreProximity() {
        let me = user("me", cleanliness: .low)
        let other = user("a", sleep: .night, cleanliness: .high, smoking: true, pets: true)
        // 30 of the 85 points available without budgets
        #expect(match(me, other).first?.score == 35)
    }

    @Test(arguments: [(500.0, 30), (1500.0, 22), (3000.0, 15), (4500.0, 7)])
    func proximity(metres: Double, expected: Int) {
        #expect(points("Proximity", user("me"), user("a", metres: metres)) == expected)
    }

    @Test(arguments: [(10000.0, 15), (8000.0, 15), (7000.0, 8), (6000.0, 8), (5000.0, 0)])
    func budget(theirs: Double, expected: Int) {
        let me = user("me", budget: 10000)
        let other = user("a", budget: theirs)
        #expect(points("Budget", me, other) == expected)
        #expect(points("Budget", other, me) == expected)
    }

    @Test func cleanliness() {
        let me = user("me", cleanliness: .low)
        #expect(points("Cleanliness", me, user("a", cleanliness: .low)) == 10)
        #expect(points("Cleanliness", me, user("a", cleanliness: .medium)) == 5)
        #expect(points("Cleanliness", me, user("a", cleanliness: .high)) == 0)
    }

    @Test func bestMatchComesFirst() {
        let result = match(user("me"), user("worse", smoking: true), user("better"))
        #expect(result.map(\.id) == ["better", "worse"])
    }
}
