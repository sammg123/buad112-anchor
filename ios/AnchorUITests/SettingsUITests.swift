import XCTest

/// Settings: the grace default, the volume floor, a test buzz button that visibly does something, and no black
/// and white section.
final class SettingsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testGraceDefaultVolumeFloorAndTestBuzz() {
        let app = XCUIApplication()
        app.launchArguments = ["-onboarded", "-resetAreas", "-freshStart", "-settings"]
        app.launchAllowingLocation()

        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 15), "Settings never opened")
        XCTAssertFalse(app.staticTexts["Black and white"].exists)
        XCTAssertFalse(app.staticTexts["BLACK AND WHITE"].exists)

        // The grace period is a stepper here, and it moves in 5 s steps.
        let more = app.buttons["settings-grace-Increment"]
        scroll(app, to: more)
        XCTAssertTrue(app.staticTexts["Grace period · 10 s"].exists)
        more.tap()
        XCTAssertTrue(app.staticTexts["Grace period · 15 s"].waitForExistence(timeout: 5))
        // The list of what happens, above, follows the new default.
        app.buttons["settings-grace-Decrement"].tap()
        XCTAssertTrue(app.staticTexts["Grace period · 10 s"].waitForExistence(timeout: 5))
        shot("1-settings-options")

        // Low, medium and high, in bars.
        let high = app.buttons["High · 8 bars"]
        scroll(app, to: high)
        XCTAssertTrue(app.buttons["Low · 1 bar"].exists)
        XCTAssertTrue(app.buttons["Medium · 4 bars"].exists)
        high.tap()
        XCTAssertTrue(high.isSelected)
        app.buttons["Medium · 4 bars"].tap()
        shot("2-settings-volume")

        // Pressing Send always says what happened.
        let send = app.buttons["Send test buzz"]
        scroll(app, to: send)
        send.tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 3) { allow.tap() }
        let sent = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Sent. It's the banner")).firstMatch
        if !sent.waitForExistence(timeout: 10) { shot("9-not-sent") }
        XCTAssertTrue(sent.exists, "pressing Send never said Sent")
        shot("3-settings-test-buzz")
    }

    @MainActor
    private func scroll(_ app: XCUIApplication, to element: XCUIElement) {
        for _ in 0..<12 where !(element.exists && element.isHittable) {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element) never came on screen")
    }

    @MainActor
    private func shot(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["ANCHOR_SHOTS"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }
}
