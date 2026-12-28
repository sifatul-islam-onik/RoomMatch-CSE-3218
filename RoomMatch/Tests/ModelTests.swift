import Foundation
import Testing
@testable import RoomMatchCore

struct RoomFilterTests {
    private func room(price: Double, gender: String = "Female") -> Room {
        Room(price: price, ownerGender: gender)
    }

    @Test func resetClearsPricesButKeepsGender() {
        var filter = RoomFilter(minPrice: 5000, maxPrice: 8000, userGender: "Female")
        filter.reset()
        #expect(filter.matches(room(price: 1000)))
        #expect(filter.matches(room(price: 9000)))
        #expect(!filter.matches(room(price: 1000, gender: "Male")))
    }

    @Test func priceRangeIncludesBothEnds() {
        let filter = RoomFilter(minPrice: 5000, maxPrice: 8000)
        #expect(filter.matches(room(price: 5000)))
        #expect(filter.matches(room(price: 8000)))
        #expect(!filter.matches(room(price: 4999)))
        #expect(!filter.matches(room(price: 8001)))
    }

    @Test func topOfSliderMeansNoUpperLimit() {
        #expect(RoomFilter().matches(room(price: 50000)))
        #expect(!RoomFilter(maxPrice: 19900).matches(room(price: 50000)))
    }
}

struct ListingFilterTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private func days(_ count: Double) -> Date { start.addingTimeInterval(count * 86_400) }

    @Test func hidesTakenAndExpiredRoomsExceptFromTheirOwner() {
        let open = Room(ownerId: "owner", createdAt: start)
        let taken = Room(ownerId: "owner", createdAt: start, isAvailable: false)
        let visitor = RoomFilter(currentUserId: "visitor")
        let owner = RoomFilter(minPrice: 5000, currentUserId: "owner")

        #expect(visitor.matches(open, now: days(29)))
        #expect(!visitor.matches(open, now: days(30)))
        #expect(!visitor.matches(taken, now: start))
        #expect(owner.matches(open, now: days(90)))
        #expect(owner.matches(taken, now: start))
    }

    @Test func confirmingStartsTheThirtyDaysAgain() {
        var room = Room(createdAt: start)
        #expect(room.daysLeft(now: start) == 30)
        #expect(room.daysLeft(now: days(31)) == 0)
        room.confirmedAt = days(31)
        #expect(room.daysLeft(now: days(31)) == 30)
        #expect(room.isListed(now: days(60)))
    }

    @Test func filtersOnlyShowRoomsThatStateTheDetail() {
        let seat = Room(type: .seat, welcomes: [.students], advanceMonths: 1)
        let flat = Room(type: .flat, welcomes: [.families], advanceMonths: 3)
        let unstated = Room()
        let rooms = [seat, flat, unstated]

        #expect(rooms.filter { RoomFilter(type: .seat).matches($0) } == [seat])
        #expect(rooms.filter { RoomFilter(tenant: .families).matches($0) } == [flat])
        #expect(rooms.filter { RoomFilter(onlySmallAdvance: true).matches($0) } == [seat])
        #expect(rooms.filter { RoomFilter().matches($0) } == rooms)
    }

    @Test func resetClearsTheNewFilters() {
        var filter = RoomFilter(type: .seat, tenant: .students, onlySmallAdvance: true, userGender: "Male", currentUserId: "me")
        filter.reset()
        #expect(filter.matches(Room()))
        #expect(filter.userGender == "Male")
        #expect(filter.currentUserId == "me")
    }
}

struct RoomDetailsTests {
    @Test func moveInCostAddsRentBillsAndAdvance() {
        #expect(Room(price: 5000, monthlyBills: 1000, advanceMonths: 2).moveInCost == 16000)
        #expect(Room(price: 5000, advanceMonths: 0).moveInCost == 5000)
        #expect(Room(price: 5000).moveInCost == nil)
    }

    @Test func warnsOnlyAboveOneMonthsAdvance() {
        #expect(!Room().asksForLargeAdvance)
        #expect(!Room(advanceMonths: 1).asksForLargeAdvance)
        #expect(Room(advanceMonths: 2).asksForLargeAdvance)
    }

    @Test func roomSurvivesSavingAndLoading() {
        let room = Room(
            id: "r", title: "T", latitude: 23.8, longitude: 90.4, price: 5000, description: "D",
            ownerId: "o", ownerName: "O", ownerGender: "Female",
            createdAt: Date(timeIntervalSince1970: 1_800_000_000), roomImageUrl: "url", roomImageFileId: "file",
            type: .seat, welcomes: [.students, .jobHolders], gateClosing: .elevenPM, guests: .daytimeOnly,
            monthlyBills: 800, advanceMonths: 1, isAvailable: false,
            confirmedAt: Date(timeIntervalSince1970: 1_800_100_000)
        )
        #expect(Room.from(room.dictionary) == room)
    }

    @Test func roomsSavedBeforeTheseDetailsStillLoad() {
        var old = Room(id: "r", createdAt: Date(timeIntervalSince1970: 1_800_000_000)).dictionary
        for key in ["welcomes", "isAvailable", "confirmedAt"] { old[key] = nil }
        let room = Room.from(old)
        #expect(room?.type == nil)
        #expect(room?.welcomes.isEmpty == true)
        #expect(room?.isAvailable == true)
        #expect(room?.confirmedAt == room?.createdAt)
    }
}

struct ModelTests {
    @Test func oldDefaultBudgetIsTreatedAsNotSet() {
        #expect(AppUser.from(AppUser(budget: 500).dictionary)?.budget == 0)
        #expect(AppUser.from(AppUser(budget: 6000).dictionary)?.budget == 6000)
    }

    @Test func userSurvivesSavingAndLoading() {
        let user = AppUser(
            id: "a", name: "A", age: 22, gender: "Female", budget: 7000,
            latitude: 23.8, longitude: 90.4, sleepSchedule: .night, cleanliness: .high,
            smoking: true, pets: true, bio: "Hi", profileImageUrl: "url", profileImageFileId: "file"
        )
        #expect(AppUser.from(user.dictionary) == user)
    }

    @Test func budgetText() {
        #expect(AppUser(budget: 0).budgetText == "Not set")
        #expect(AppUser(budget: 5000).budgetText.hasSuffix("0/mo"))
        #expect(AppUser(budget: 20000).budgetText.hasSuffix("0+/mo"))
    }

    /// The map relies on this to redraw a room after it is edited.
    @Test func editedRoomIsNotEqualToTheOriginal() {
        let original = Room(id: "r", price: 5000)
        var edited = original
        edited.price = 6000
        #expect(edited != original)
    }
}
