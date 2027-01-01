import XCTest

/// Runs the real app against the local Firebase emulators, with the repository's Firestore rules.
/// See the UI tests section of the README.
@MainActor
final class RoomMatchUITests: XCTestCase {
    private let password = "roommatch123"
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    // MARK: - Helpers

    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["USE_FIREBASE_EMULATOR"] = "1"
        app.launch()
        XCTAssertTrue(app.textFields["Email"].waitForExistence(timeout: 30), "The sign-in screen did not appear")
        return app
    }

    private func signIn(_ user: String) -> XCUIApplication {
        let app = launch()
        fill(app.textFields["Email"], "\(user)@example.com")
        fill(app.secureTextFields["Password"], password + "\n")
        if app.buttons["submitAuth"].exists { app.buttons["submitAuth"].tap() }
        waitForMainScreen(app)
        return app
    }

    private func waitForMainScreen(_ app: XCUIApplication) {
        let deadline = Date().addingTimeInterval(60)
        while Date() < deadline {
            dismissSystemPrompts(app)
            if app.tabBars.buttons["Explore"].exists && app.tabBars.buttons["Explore"].isHittable { break }
            usleep(500_000)
        }
        XCTAssertTrue(app.tabBars.buttons["Explore"].exists, "Sign-in did not finish")
        sleep(3)
        dismissSystemPrompts(app)
    }

    private func dismissSystemPrompts(_ app: XCUIApplication) {
        for button in [springboard.buttons["Allow While Using App"], springboard.buttons["Not Now"], app.buttons["Not Now"]] where button.exists {
            button.tap()
        }
    }

    private func fill(_ field: XCUIElement, _ text: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 15), "Missing field \(field)")
        field.tap()
        field.typeText(text)
    }

    private func open(_ tab: String, in app: XCUIApplication) {
        let button = app.tabBars.buttons[tab]
        // A system prompt can cover the screen and swallow the first tap
        for _ in 0..<5 where !button.isSelected {
            dismissSystemPrompts(app)
            button.tap()
            sleep(1)
        }
        XCTAssertTrue(button.isSelected, "Could not open \(tab)")
    }

    private func text(_ part: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func button(_ part: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    private func expect(_ element: XCUIElement, _ message: String, timeout: TimeInterval = 20) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), message)
    }

    private func expectGone(_ element: XCUIElement, _ message: String) {
        XCTAssertTrue(element.waitForNonExistence(timeout: 20), message)
    }

    private func snap(_ name: String) {
        sleep(1)
        dismissSystemPrompts(XCUIApplication())
        sleep(1)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: - Tests

    func test1_tourOfEveryScreen() {
        var app = launch()
        snap("04-auth-signin")
        app.segmentedControls.buttons["Register"].tap()
        snap("05-auth-register")

        app = signIn("nadia")
        let seat = button("Road 7, Dhanmondi", in: app)
        expect(seat, "The seat is missing from the map", timeout: 40)
        sleep(6) // map tiles
        XCTAssertFalse(button("Boys mess", in: app).exists, "A room for another gender is shown")
        XCTAssertFalse(button("Old listing", in: app).exists, "An expired room is shown")
        snap("06-map-explore")

        seat.tap()
        expect(text("to move in", in: app), "The room card did not open")
        snap("02-room-detail-card")
        app.buttons["All details"].tap()
        expect(text("Gate closes", in: app), "The room details did not open")
        snap("08-room-details")
        app.buttons["Done"].tap()
        app.buttons["Close"].tap()

        app.buttons["Filter"].tap()
        expect(text("Price Range", in: app), "The filters did not open")
        snap("07-filter-rooms")
        app.buttons["Apply"].tap()

        open("Matches", in: app)
        expect(text("Tasnim Akter", in: app), "No matches were found")
        XCTAssertFalse(text("Rafi Hasan", in: app).exists, "Someone of another gender was matched")
        snap("01-roommate-matches")

        open("Messages", in: app)
        expect(text("Tasnim Akter", in: app), "The conversation is missing")
        snap("09-messages")
        text("Tasnim Akter", in: app).tap()
        expect(text("Don't send money", in: app), "The payment warning is missing")
        snap("10-chat")

        open("Add Room", in: app)
        sleep(4)
        snap("03-add-room")
        open("Profile", in: app)
        expect(text("Monthly budget", in: app), "The profile did not load")
        snap("11-profile")
    }

    func test2_sendMessageAndReceiveIt() {
        var app = signIn("nadia")
        open("Messages", in: app)
        expect(text("Tasnim Akter", in: app), "The conversation is missing")
        text("Tasnim Akter", in: app).tap()
        let message = "See you on Friday"
        let field = app.descendants(matching: .any).matching(NSPredicate(format: "placeholderValue == 'Message...'")).firstMatch
        fill(field, message)
        app.buttons["Send"].tap()
        expect(text(message, in: app), "The message did not appear")
        sleep(3)
        XCTAssertFalse(text("Message not sent", in: app).exists, "The message was refused")

        app = signIn("tasnim")
        open("Messages", in: app)
        expect(text(message, in: app), "The other person did not receive the message")
    }

    func test3_postTakeAndDeleteRoom() {
        let app = signIn("sumaiya")
        open("Add Room", in: app)
        let map = app.maps.firstMatch
        expect(map, "The room map is missing")
        sleep(3)
        map.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap()
        expect(text("Pinned:", in: app), "Tapping the map did not pin the room")

        fill(app.textFields["Room Address"], "Test Lane 12\n")
        fill(app.textFields["Monthly Rent (৳)"], "6000")
        app.swipeUp()
        choose("Seat", from: "Type", in: app)
        choose("2 months", from: "Advance", in: app)
        expect(text("more than one month", in: app), "The advance warning is missing")
        snap("12-advance-warning")
        for _ in 0..<4 where !app.buttons["Post Room"].isHittable { app.swipeUp() }
        app.buttons["Post Room"].tap()

        sleep(4)
        open("Profile", in: app)
        expect(text("Test Lane 12", in: app), "The new room is not on the profile")
        let taken = app.buttons["Mark as taken"].firstMatch
        for _ in 0..<4 where !taken.isHittable { app.swipeUp() }
        taken.tap()
        expect(text("Marked as taken", in: app), "The room was not marked as taken")
        snap("13-my-rooms")
    }

    func test4_blockReportAndUnblock() {
        let app = signIn("nadia")
        open("Messages", in: app)
        expect(text("Farzana Haque", in: app), "The conversation is missing")
        text("Farzana Haque", in: app).tap()

        app.buttons["Safety options"].tap()
        app.buttons["Report"].tap()
        expect(text("Reason", in: app), "The report form did not open")
        text("Reason", in: app).tap()
        let reason = text("Harassment or threats", in: app)
        expect(reason, "The report reasons are missing")
        reason.tap()
        snap("14-report")
        app.buttons["Send"].firstMatch.tap()
        expect(text("Report Sent", in: app), "The report was refused")
        app.buttons["Done"].tap()

        app.buttons["Safety options"].tap()
        app.buttons["Block"].tap()
        app.alerts.buttons["Block"].tap()
        expect(text("You blocked Farzana", in: app), "The block was refused")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        expectGone(text("Farzana Haque", in: app), "A blocked person is still in Messages")
        open("Matches", in: app)
        expect(text("Tasnim Akter", in: app), "No matches were found")
        XCTAssertFalse(text("Farzana Haque", in: app).exists, "A blocked person is still in Matches")

        open("Profile", in: app)
        let blocked = button("Blocked people", in: app)
        for _ in 0..<4 where !blocked.isHittable { app.swipeUp() }
        blocked.tap()
        expect(text("Farzana Haque", in: app), "The blocked list is empty")
        app.buttons["Unblock"].tap()
        expect(text("No One Blocked", in: app), "The person was not unblocked")
    }

    func test5_registerAndEditProfile() {
        let app = launch()
        app.segmentedControls.buttons["Register"].tap()
        fill(app.textFields["Full Name"], "Mim Chowdhury")
        fill(app.textFields["Age"], "21")
        app.buttons["genderPicker"].tap()
        app.buttons["Female"].tap()
        fill(app.textFields["Email"], "mim@example.com")
        fill(app.secureTextFields["Password"], password + "\n")
        if app.buttons["submitAuth"].exists { app.buttons["submitAuth"].tap() }
        waitForMainScreen(app)

        sleep(6) // map tiles
        snap("16-new-user-map")
        open("Profile", in: app)
        expect(text("Mim Chowdhury", in: app), "The new profile did not load")
        app.buttons["Edit"].tap()
        let budget = app.sliders.firstMatch
        for _ in 0..<4 where !budget.isHittable { app.swipeUp() }
        budget.adjust(toNormalizedSliderPosition: 0.4)
        snap("15-edit-profile")
        app.buttons["Save"].tap()
        expectGone(app.buttons["Save"], "The profile was not saved")
        expectGone(text("Not set", in: app), "The budget was not saved")
        expect(text("21 • Female", in: app), "The chosen gender was not saved")
    }

    func test6_wrongPassword() {
        let app = launch()
        fill(app.textFields["Email"], "nadia@example.com")
        fill(app.secureTextFields["Password"], "not-the-password\n")
        if app.buttons["submitAuth"].exists { app.buttons["submitAuth"].tap() }
        expect(text("Wrong email or password", in: app), "A wrong password is not explained")
        XCTAssertFalse(app.tabBars.buttons["Explore"].exists, "A wrong password was accepted")
    }

    private func choose(_ option: String, from picker: String, in app: XCUIApplication) {
        let control = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", picker)).firstMatch
        expect(control, "Missing picker \(picker)")
        for _ in 0..<4 where !control.isHittable { app.swipeUp() }
        control.tap()
        let choice = app.buttons[option].firstMatch
        expect(choice, "Missing option \(option)")
        choice.tap()
    }
}
