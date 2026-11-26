import Foundation

/// One stretch of walking from the motion chip: step distance and which way the phone faced.
struct WalkSegment: Equatable, Sendable {
    let time: Date
    let meters: Double
    /// Radians, in any fixed frame (only turns matter).
    let heading: Double
}

/// Walking, as a path: each stretch of steps laid along the way you turned. Only the net distance counts (how
/// far the path ends from where it began), so pacing back and forth adds nothing, and how the phone sits in a
/// pocket doesn't matter (turning the whole path doesn't change its length).
struct WalkEvidence: Equatable, Sendable {
    static let windowSeconds = 180.0

    let segments: [WalkSegment]

    init(segments: [WalkSegment] = []) {
        self.segments = segments
    }

    func adding(_ segment: WalkSegment) -> WalkEvidence {
        WalkEvidence(segments: (segments + [segment]).filter { segment.time.timeIntervalSince($0.time) <= Self.windowSeconds })
    }

    /// Net meters walked in the last 3 minutes.
    func netMeters(at now: Date) -> Double {
        let recent = segments.filter { now.timeIntervalSince($0.time) <= Self.windowSeconds }
        let east = recent.reduce(0) { $0 + $1.meters * sin($1.heading) }
        let north = recent.reduce(0) { $0 + $1.meters * cos($1.heading) }
        return (east * east + north * north).squareRoot()
    }
}

/// Whether new steps are real walking. Shaking a phone makes the step counter count, but iOS's activity detection
/// (which looks at the motion pattern over several seconds) doesn't call it walking. iOS reports an activity when it
/// changes, so this follows the latest one: steps count while it says walking or running with at least medium
/// confidence, and for a few seconds after it says you stopped (step reports arrive a little late). Any report iOS
/// isn't sure of changes nothing. Without activity data (an older phone) the step counter decides alone, as before.
struct WalkingCheck: Equatable, Sendable {
    /// Steps reported this long after iOS says you stopped still count.
    static let carrySeconds = 10.0

    private(set) var isAvailable: Bool
    /// The latest sure answer: walking or not. Nil before the first one.
    private(set) var isWalking: Bool?
    private(set) var stoppedAt: Date?

    init(isAvailable: Bool = true) {
        self.isAvailable = isAvailable
    }

    func reporting(moving: Bool, sure: Bool, at time: Date) -> WalkingCheck {
        if !sure { return self }
        var next = self
        if moving {
            next.isWalking = true
            next.stoppedAt = nil
        } else {
            if next.isWalking != false { next.stoppedAt = next.isWalking == true ? time : nil }
            next.isWalking = false
        }
        return next
    }

    func allowsSteps(at now: Date) -> Bool {
        guard isAvailable, let isWalking else { return true }
        if isWalking { return true }
        guard let stoppedAt else { return false }
        return now.timeIntervalSince(stoppedAt) <= Self.carrySeconds
    }
}

/// Leaving your own anchor takes two keys, both holding for 5 s in a row (the buffer that confirms the exit):
/// - GPS: your dot is past the line (its fuzz circle at least half outside your circle);
/// - walking: the motion chip shows you walked at least 60% of the radius away, in the last 3 minutes.
/// GPS drifting while you sit has no steps; shaking the phone has steps but doesn't move GPS. Cheating takes both.
/// Without motion data (permission off) there is no walking key, so GPS alone decides, past the full error margin.
enum AnchorExit {
    static let walkShareOfRadius = 0.6
    /// Both keys have to say "out" this long, across real readings, before you're let go.
    static let exitConfirmSeconds = 5.0
    static let minWalkMeters = 10.0

    static func requiredWalkMeters(radius: Double) -> Double {
        max(radius * walkShareOfRadius, minWalkMeters)
    }

    /// The GPS key's check of one position: in while more than half the fuzz circle is inside, out otherwise.
    static func fit(center: GeoPoint, fuzz: Double, in zone: Zone) -> CircleFit {
        ZoneGeometry.insideShare(center: center, radius: max(fuzz, 1), in: zone.polygon) > ZoneGeometry.mostlyInsideShare
            ? .mostlyInside : .fullyOutside
    }

    /// `walkedOut` is nil without motion data: then GPS alone decides (with the stricter whole-circle rule).
    /// `confirmedFor`: how long both keys (or GPS alone, without motion data) have said "out", if they do.
    /// No walking means locked, however long GPS has you outside. It doesn't wait for the 10 s building check.
    static func lock(building: BuildingPresence.State, walkedOut: Bool?, confirmedFor: TimeInterval? = nil) -> ZoneLock {
        if walkedOut == false { return building == .unknown ? .undecided : .locked(areaID: nil) }
        if (confirmedFor ?? 0) >= exitConfirmSeconds { return .free }
        return building == .unknown ? .undecided : .locked(areaID: nil)
    }
}
