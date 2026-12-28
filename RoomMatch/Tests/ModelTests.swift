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
