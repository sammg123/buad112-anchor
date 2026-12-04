import Foundation
import Testing
@testable import Anchor

// MARK: - Grace period: a default in Settings, a pick for one session on the start screen

@Suite("Grace default and session pick")
struct GraceChoiceTests {
    @Test("every start begins at the default from Settings")
    func startsAtDefault() {
        let choice = GraceChoice(defaultSeconds: 20)
        #expect(choice.defaultSeconds == 20)
        #expect(choice.sessionSeconds == 20)
        #expect(!choice.isCustom)
    }

    @Test("changing it on the start screen is for that session only; the default stays")
    func sessionPick() {
        let choice = GraceChoice(defaultSeconds: 10).choosing(30)
        #expect(choice.sessionSeconds == 30)
        #expect(choice.defaultSeconds == 10)
        #expect(choice.isCustom)
    }

    @Test("after a session the start screen is back at the default")
    func resetsAfterSession() {
        let choice = GraceChoice(defaultSeconds: 10).choosing(45).reset()
        #expect(choice.sessionSeconds == 10)
        #expect(!choice.isCustom)
    }

    @Test("leaving Anchor drops the pick, so a session that starts by itself later uses the default")
    func leavingApp() {
        let picked = GraceChoice(defaultSeconds: 10).choosing(45)
        #expect(picked.leavingApp(isStarting: false).sessionSeconds == 10)
        // Mid-start (waiting for GPS or the zone), the pick is for the session about to begin: keep it.
        #expect(picked.leavingApp(isStarting: true).sessionSeconds == 45)
        #expect(picked.leavingApp(isStarting: false).defaultSeconds == 10)
    }

    @Test("a new default in Settings becomes the start screen's value at once")
    func newDefault() {
        let choice = GraceChoice(defaultSeconds: 10).choosing(45).settingDefault(25)
        #expect(choice.defaultSeconds == 25)
        #expect(choice.sessionSeconds == 25)
    }

    @Test("both stay inside 0 to 60 s", arguments: [(-5.0, 0.0), (0.0, 0.0), (60.0, 60.0), (300.0, 60.0)])
    func clamped(input: Double, expected: Double) {
        #expect(GraceChoice(defaultSeconds: input).defaultSeconds == expected)
        #expect(GraceChoice(defaultSeconds: 10).choosing(input).sessionSeconds == expected)
        #expect(GraceChoice(defaultSeconds: 10).settingDefault(input).defaultSeconds == expected)
    }

    @Test("a value that isn't a number falls back to the 10 s default")
    func notANumber() {
        #expect(GraceChoice(defaultSeconds: .nan).defaultSeconds == PickupRule.defaultGraceSeconds)
        #expect(GraceChoice(defaultSeconds: 20).choosing(.nan).sessionSeconds == PickupRule.defaultGraceSeconds)
    }
}

// MARK: - Volume floor: low, medium, high

@Suite("Volume floor")
struct VolumeFloorTests {
    @Test("low is 1 bar, medium 4, high 8, out of 16")
    func bars() {
        #expect(VolumeFloor.low.bars == 1)
        #expect(VolumeFloor.medium.bars == 4)
        #expect(VolumeFloor.high.bars == 8)
        #expect(VolumeFloor.low.fraction == 1.0 / 16)
        #expect(VolumeFloor.medium.fraction == 4.0 / 16)
        #expect(VolumeFloor.high.fraction == 8.0 / 16)
        #expect(VolumeFloor.allCases == [.low, .medium, .high])
    }

    @Test("each option says its bars in words")
    func labels() {
        #expect(VolumeFloor.low.label == "Low · 1 bar")
        #expect(VolumeFloor.medium.label == "Medium · 4 bars")
        #expect(VolumeFloor.high.label == "High · 8 bars")
    }

    @Test("volume under the chosen floor is pushed back up to it; at or over it is left alone",
          arguments: VolumeFloor.allCases)
    func corrected(floor: VolumeFloor) {
        #expect(VolumeRule.corrected(0, floor: floor) == floor.fraction)
        #expect(VolumeRule.corrected(floor.fraction - 0.03, floor: floor) == floor.fraction)
        #expect(VolumeRule.corrected(floor.fraction, floor: floor) == nil)
        #expect(VolumeRule.corrected(floor.fraction + 0.03, floor: floor) == nil)
        #expect(VolumeRule.corrected(1, floor: floor) == nil)
    }

    @Test("medium unless chosen, and a saved value nobody recognizes falls back to medium")
    func saved() {
        #expect(VolumeFloor.standard == .medium)
        #expect(VolumeFloor(saved: nil) == .medium)
        #expect(VolumeFloor(saved: "deafening") == .medium)
        #expect(VolumeFloor(saved: "high") == .high)
    }

    @Test("the choice survives a relaunch")
    func stored() throws {
        let name = "anchor.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(SessionStore(defaults: defaults).volumeFloor == .medium)
        SessionStore(defaults: defaults).volumeFloor = .low
        #expect(SessionStore(defaults: defaults).volumeFloor == .low)
    }
}

// MARK: - Test buzz

@Suite("Test buzz")
struct TestBuzzTests {
    @Test("the button says what happened: sent, or notifications are off")
    func outcome() {
        #expect(TestBuzz.outcome(notificationsAllowed: true) == .sent)
        #expect(TestBuzz.outcome(notificationsAllowed: false) == .notificationsOff)
    }

    @Test("the notice says whether to expect sound")
    func wording() {
        #expect(TestBuzz.body(silent: false) == "You should hear and feel this.")
        #expect(TestBuzz.body(silent: true) == "Library mode: you should feel this, not hear it.")
    }
}
