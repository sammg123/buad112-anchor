import Foundation

/// A wall-clock reading paired with the phone's own running time since it was turned on, taken at the same moment.
/// Changing the date and time in Settings moves the wall clock but not the running time.
struct ClockMark: Codable, Equatable, Sendable {
    let wall: Date
    /// Seconds since the phone started, counting time asleep (resets when the phone restarts).
    let uptime: Double

    static func now() -> ClockMark { ClockMark(wall: Date(), uptime: ClockGuard.uptime()) }
}

/// Session time follows how long really passed, so setting the phone's clock ahead can't finish a session early and
/// setting it back can't stretch one.
enum ClockGuard {
    /// Wall clock and running time can disagree by this much without it counting as a clock change.
    static let toleranceSeconds = 2.0
    /// After a restart the running time starts over; a restart itself takes about this long.
    static let restartAllowanceSeconds = 120.0

    /// Running time since the phone started, including time asleep. Not affected by changing the date and time.
    static func uptime() -> Double {
        Double(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1_000_000_000
    }

    /// How far the wall clock moved beyond the time that really passed between two marks: positive when it was set
    /// ahead, negative when set back, 0 when it agrees (within the tolerance).
    static func skew(from earlier: ClockMark, to later: ClockMark) -> Double {
        let wallGap = later.wall.timeIntervalSince(earlier.wall)
        if later.uptime >= earlier.uptime {
            let skew = wallGap - (later.uptime - earlier.uptime)
            return abs(skew) > toleranceSeconds ? skew : 0
        }
        // The phone restarted in between, so the running time can't say how long passed. At most the time since the
        // restart plus the restart itself; a wall clock that went backwards was set back.
        if wallGap < 0 { return wallGap }
        let allowed = later.uptime + restartAllowanceSeconds
        return wallGap > allowed ? wallGap - allowed : 0
    }
}
