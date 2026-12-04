import XCTest

extension XCUIApplication {
    /// Launch, and get through the location question if the simulator has never answered it. A fresh install
    /// lands on the permissions screen, which used to fail every test at its first step.
    @MainActor
    func launchAllowingLocation() {
        launch()
        let ask = buttons["Allow Location"]
        if ask.waitForExistence(timeout: 4) { ask.tap() }
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
        if allow.waitForExistence(timeout: 4) { allow.tap() }
    }
}
