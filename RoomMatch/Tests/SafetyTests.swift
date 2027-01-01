import Testing
@testable import RoomMatchCore

struct SafetyTests {
    @Test(arguments: [
        "Send 2000 to my bKash", "NAGAD number dibo?", "Please send money today",
        "You must pay the advance first", "অগ্রিম দিতে হবে", "বিকাশ করেন"
    ])
    func noticesMessagesAboutPaying(text: String) {
        #expect(PaymentCheck.mentionsPayment(text))
    }

    @Test(arguments: ["Hi, is the room free?", "Thanks in advance!", "Can I visit on Friday?", ""])
    func ignoresOrdinaryMessages(text: String) {
        #expect(!PaymentCheck.mentionsPayment(text))
    }

    @Test func blockedOwnersRoomsStayHiddenAfterReset() {
        var filter = RoomFilter(currentUserId: "me", blockedUserIds: ["blocked"])
        #expect(!filter.matches(Room(ownerId: "blocked")))
        #expect(filter.matches(Room(ownerId: "someone")))
        filter.reset()
        #expect(!filter.matches(Room(ownerId: "blocked")))
    }

    @Test func reportKeepsWithinTheLengthTheRulesAllow() {
        let report = UserReport(
            reporterId: "me", reportedUserId: "them", roomId: "r",
            reason: .harassment, details: String(repeating: "a", count: 1500)
        )
        let saved = report.dictionary
        #expect((saved["details"] as? String)?.count == UserReport.maxDetailsLength)
        #expect(saved["reason"] as? String == "Harassment or threats")
        #expect(saved["roomId"] as? String == "r")
    }

    @Test func blockedUserLoadsWithoutAName() {
        #expect(BlockedUser.from(["id": "a", "name": "A"]) == BlockedUser(id: "a", name: "A"))
        #expect(BlockedUser.from(["id": "a"])?.name == "Unknown")
        #expect(BlockedUser.from([:]) == nil)
    }
}
