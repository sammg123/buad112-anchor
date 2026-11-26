import Foundation

/// What the student chose on the cover before starting.
struct SessionConfig: Codable, Equatable, Sendable {
    let studyMinutes: Int
    /// A dropped anchor's lock radius (nil for a zone session).
    let radiusMeters: Double?
    /// Library mode: vibration only, no voice, alarm or sound, and no volume floor. Optional so settings saved
    /// before it existed still load.
    let library: Bool?
    /// The whole session's grace in seconds: unlocked time out of Anchor that is free, used up across all unlocks.
    let grace: Double?
    /// The no-phone zone and study area the session started in (nil in sessions saved before zones).
    let zoneID: String?
    let areaID: String?

    init(studyMinutes: Int, library: Bool = false, grace: Double = PickupRule.defaultGraceSeconds,
         radiusMeters: Double? = nil, zoneID: String? = nil, areaID: String? = nil) {
        self.studyMinutes = studyMinutes
        self.radiusMeters = radiusMeters
        self.library = library
        self.grace = grace
        self.zoneID = zoneID
        self.areaID = areaID
    }

    var isLibrary: Bool { library ?? false }
    var graceSeconds: Double { grace ?? PickupRule.defaultGraceSeconds }
}

/// One study session. A value: every change returns a new Session.
///
/// Three clocks, and only one moves at a time:
/// - study: in the zone and off the phone,
/// - phone: in the zone and on the phone (it never resets during a session),
/// - away: out of the zone; the phone is free there and nothing else counts.
struct Session: Codable, Equatable, Sendable {
    let config: SessionConfig
    /// Where this session is locked: a no-phone zone, or the circle around a dropped anchor. Nil only for sessions
    /// saved before zones existed; those use a circle of the chosen radius around the anchor.
    let zone: Zone?
    let anchor: GeoPoint
    let anchorAccuracy: Double
    let startedAt: Date
    let lastTick: Date
    let studiedSeconds: Double
    let phoneSeconds: Double
    /// Phone time in the current pickup only.
    let stintSeconds: Double
    let longestStintSeconds: Double
    let awaySeconds: Double
    let onPhone: Bool
    let away: Bool
    let pickups: Int
    let finishedAt: Date?
    /// Faked location readings seen during the session (nil in sessions saved before it was counted).
    let spoofed: Int?
    /// Times the phone's date and time were changed during the session (nil in sessions saved before it was counted).
    let clockChanges: Int?
    /// Seconds of the session's one grace budget already spent (nil in sessions saved before it was cumulative).
    let graceUsed: Double?

    static func start(config: SessionConfig, zone: Zone, anchorAccuracy: Double = 0, at now: Date) -> Session {
        Session(config: config, zone: zone, anchor: zone.center, anchorAccuracy: anchorAccuracy, startedAt: now, lastTick: now,
                studiedSeconds: 0, phoneSeconds: 0, stintSeconds: 0, longestStintSeconds: 0, awaySeconds: 0,
                onPhone: false, away: false, pickups: 0, finishedAt: nil, spoofed: 0, clockChanges: 0, graceUsed: 0)
    }

    /// Where Stop is locked: the zone, or for a session saved before zones, a circle around its anchor.
    var area: Zone { zone ?? Zone.circle(center: anchor, radius: config.radiusMeters ?? Self.legacyRadiusMeters) }

    /// "Leavey Library · Study Room 2", or just the zone's name.
    var placeName: String {
        [area.name, area.area(config.areaID)?.name].compactMap { $0 }.joined(separator: " · ")
    }

    /// Dropped anywhere with "Drop anchor here" (or saved before zones), rather than started in a zone.
    var isDroppedAnchor: Bool { area.isDroppedAnchor }

    /// The place name for the Lock Screen: a zone's name and study area, or nothing for your own spot.
    var lockScreenPlace: String? { isDroppedAnchor ? nil : placeName }

    var spoofedReadings: Int { spoofed ?? 0 }

    /// A dropped anchor moved onto a sharper reading (its first minute only). Clocks are untouched.
    func reanchored(to zone: Zone, accuracy: Double) -> Session {
        Session(config: config, zone: zone, anchor: zone.center, anchorAccuracy: accuracy, startedAt: startedAt,
                lastTick: lastTick, studiedSeconds: studiedSeconds, phoneSeconds: phoneSeconds, stintSeconds: stintSeconds,
                longestStintSeconds: longestStintSeconds, awaySeconds: awaySeconds, onPhone: onPhone, away: away,
                pickups: pickups, finishedAt: finishedAt, spoofed: spoofed, clockChanges: clockChanges, graceUsed: graceUsed)
    }

    /// One more faked reading seen.
    func countingSpoof() -> Session { copy(spoofed: spoofedReadings + 1) }

    /// Grace seconds spent so far across all unlocks of this session.
    var graceSpent: Double { graceUsed ?? 0 }

    /// What is left of the session's one grace budget. It never refills.
    var graceLeft: Double { PickupRule.graceLeft(budget: config.graceSeconds, used: graceSpent) }

    /// An unlock stretch of `seconds` out of Anchor ended: spend that much of the budget (never more than is left).
    func spendingGrace(_ seconds: Double) -> Session {
        // Away from the zone the phone is free, so unlocking there costs no grace.
        let spend = PickupRule.graceSpent(elapsed: seconds, left: graceLeft)
        guard spend > 0, !away else { return self }
        return copy(graceUsed: graceSpent + spend)
    }

    var clockChangeCount: Int { clockChanges ?? 0 }

    /// The phone's clock was moved by `skew` seconds (see `ClockGuard`). The session's own times move with it, so the
    /// next tick counts only the time that really passed. A finished session never changes.
    func shiftingClock(by skew: Double) -> Session {
        guard skew != 0, !isComplete else { return self }
        return Session(config: config, zone: zone, anchor: anchor, anchorAccuracy: anchorAccuracy,
                       startedAt: startedAt.addingTimeInterval(skew), lastTick: lastTick.addingTimeInterval(skew),
                       studiedSeconds: studiedSeconds, phoneSeconds: phoneSeconds, stintSeconds: stintSeconds,
                       longestStintSeconds: longestStintSeconds, awaySeconds: awaySeconds, onPhone: onPhone, away: away,
                       pickups: pickups, finishedAt: finishedAt, spoofed: spoofed, clockChanges: clockChangeCount + 1, graceUsed: graceUsed)
    }

    private static let legacyRadiusMeters = 25.0

    var targetSeconds: Double { Double(config.studyMinutes) * 60 }
    var remainingSeconds: Double { max(0, targetSeconds - studiedSeconds) }
    var isComplete: Bool { finishedAt != nil }
    /// The phone clock (and the buzzing) only runs at the anchor.
    var isOnPhoneCounting: Bool { onPhone && !away && !isComplete }
    var isStudying: Bool { !onPhone && !away && !isComplete }

    /// Move the clocks up to `now`. A finished session never changes.
    func advanced(to now: Date) -> Session {
        guard !isComplete else { return self }
        let dt = max(0, now.timeIntervalSince(lastTick))
        let tickTime = max(now, lastTick)
        if isStudying, studiedSeconds + dt >= targetSeconds {
            let needed = targetSeconds - studiedSeconds
            let doneAt = lastTick.addingTimeInterval(needed)
            return copy(lastTick: doneAt, studiedSeconds: targetSeconds, finishedAt: .some(doneAt))
        }
        return copy(
            lastTick: tickTime,
            studiedSeconds: studiedSeconds + (isStudying ? dt : 0),
            phoneSeconds: phoneSeconds + (isOnPhoneCounting ? dt : 0),
            stintSeconds: stintSeconds + (isOnPhoneCounting ? dt : 0),
            longestStintSeconds: max(longestStintSeconds, stintSeconds + (isOnPhoneCounting ? dt : 0)),
            awaySeconds: awaySeconds + (away ? dt : 0)
        )
    }

    func settingPhone(_ value: Bool, at now: Date) -> Session {
        let current = advanced(to: now)
        guard !current.isComplete, current.onPhone != value else { return current }
        let isPickup = value && !current.away
        return current.copy(
            stintSeconds: value ? 0 : current.stintSeconds,
            onPhone: value,
            pickups: current.pickups + (isPickup ? 1 : 0)
        )
    }

    /// The phone was locked `unseenSeconds` before iOS said so. Those seconds of this pickup go back to the
    /// study timer, and a pickup that fits entirely inside them (locking with Anchor open) is not a pickup.
    func lockedPhone(at now: Date, unseenSeconds: Double) -> Session {
        let current = advanced(to: now)
        guard !current.isComplete, current.onPhone else { return current }
        let refund = min(max(0, unseenSeconds), current.stintSeconds, current.remainingSeconds)
        let wasLag = current.stintSeconds > 0 && current.stintSeconds <= unseenSeconds
        return current.copy(
            studiedSeconds: current.studiedSeconds + refund,
            phoneSeconds: current.phoneSeconds - refund,
            stintSeconds: 0,
            longestStintSeconds: current.longestStintSeconds == current.stintSeconds
                ? current.stintSeconds - refund : current.longestStintSeconds,
            onPhone: false,
            pickups: current.pickups - (wasLag ? 1 : 0)
        )
    }

    func settingAway(_ value: Bool, at now: Date) -> Session {
        let current = advanced(to: now)
        guard !current.isComplete, current.away != value else { return current }
        return current.copy(away: value)
    }

    /// When the timer will hit zero if nothing changes, or nil while the study clock is stopped.
    func projectedFinish(from now: Date) -> Date? {
        let current = advanced(to: now)
        guard current.isStudying else { return nil }
        return now.addingTimeInterval(current.remainingSeconds)
    }

    private func copy(
        lastTick: Date? = nil,
        studiedSeconds: Double? = nil,
        phoneSeconds: Double? = nil,
        stintSeconds: Double? = nil,
        longestStintSeconds: Double? = nil,
        awaySeconds: Double? = nil,
        onPhone: Bool? = nil,
        away: Bool? = nil,
        pickups: Int? = nil,
        finishedAt: Date?? = nil,
        spoofed: Int? = nil,
        graceUsed: Double? = nil
    ) -> Session {
        Session(
            config: config, zone: zone, anchor: anchor, anchorAccuracy: anchorAccuracy, startedAt: startedAt,
            lastTick: lastTick ?? self.lastTick,
            studiedSeconds: studiedSeconds ?? self.studiedSeconds,
            phoneSeconds: phoneSeconds ?? self.phoneSeconds,
            stintSeconds: stintSeconds ?? self.stintSeconds,
            longestStintSeconds: longestStintSeconds ?? self.longestStintSeconds,
            awaySeconds: awaySeconds ?? self.awaySeconds,
            onPhone: onPhone ?? self.onPhone,
            away: away ?? self.away,
            pickups: pickups ?? self.pickups,
            finishedAt: finishedAt ?? self.finishedAt,
            spoofed: spoofed ?? self.spoofed,
            clockChanges: clockChanges,
            graceUsed: graceUsed ?? self.graceUsed
        )
    }
}
