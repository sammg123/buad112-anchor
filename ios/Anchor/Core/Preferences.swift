import Foundation

/// The grace period lives in two places: Settings holds the default every start screen begins with, and the start
/// screen may pick a different one for the session about to start. A value: every change returns a new one.
struct GraceChoice: Equatable, Sendable {
    let defaultSeconds: Double
    let sessionSeconds: Double

    init(defaultSeconds: Double) {
        let seconds = PickupRule.clampedGrace(defaultSeconds)
        self.init(defaultSeconds: seconds, sessionSeconds: seconds)
    }

    private init(defaultSeconds: Double, sessionSeconds: Double) {
        self.defaultSeconds = defaultSeconds
        self.sessionSeconds = sessionSeconds
    }

    /// The start screen differs from the default.
    var isCustom: Bool { sessionSeconds != defaultSeconds }

    /// Settings: a new default, which the start screen takes on at once.
    func settingDefault(_ seconds: Double) -> GraceChoice {
        GraceChoice(defaultSeconds: seconds)
    }

    /// The start screen: this session only.
    func choosing(_ seconds: Double) -> GraceChoice {
        GraceChoice(defaultSeconds: defaultSeconds, sessionSeconds: PickupRule.clampedGrace(seconds))
    }

    /// A session ended: the next start screen is back at the default.
    func reset() -> GraceChoice {
        GraceChoice(defaultSeconds: defaultSeconds)
    }

    /// Anchor left the screen. A pick is for the session being started right then, so unless one is on its way
    /// (waiting for GPS or the zone) it is dropped: a session that starts by itself later uses the default.
    func leavingApp(isStarting: Bool) -> GraceChoice {
        isStarting ? self : reset()
    }
}

/// How quiet the phone may get during a session (outside library mode), in the 16 bars of the volume slider.
enum VolumeFloor: String, CaseIterable, Codable, Sendable, Identifiable {
    case low, medium, high

    static let barCount = 16
    static let standard = VolumeFloor.medium

    /// What was saved, or the standard floor when nothing (or nothing recognizable) was.
    init(saved: String?) {
        self = saved.flatMap(VolumeFloor.init(rawValue:)) ?? .standard
    }

    var id: String { rawValue }

    var bars: Int {
        switch self {
        case .low: 1
        case .medium: 4
        case .high: 8
        }
    }

    /// The same floor as the 0...1 volume iOS reports.
    var fraction: Float { Float(bars) / Float(Self.barCount) }

    var name: String {
        switch self {
        case .low: "Low"
        case .medium: "Medium"
        case .high: "High"
        }
    }

    var label: String { "\(name) · \(bars) bar\(bars == 1 ? "" : "s")" }
}

/// Settings' "Send test buzz" button.
enum TestBuzz {
    enum Outcome: Equatable, Sendable { case sent, notificationsOff }

    static func outcome(notificationsAllowed: Bool) -> Outcome {
        notificationsAllowed ? .sent : .notificationsOff
    }

    static let title = "Test buzz"

    static func body(silent: Bool) -> String {
        silent ? "Library mode: you should feel this, not hear it." : "You should hear and feel this."
    }
}
