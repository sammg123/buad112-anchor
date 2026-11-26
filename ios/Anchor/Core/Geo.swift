import Foundation

/// A point on Earth in degrees.
struct GeoPoint: Codable, Equatable, Sendable {
    let lat: Double
    let lng: Double
}

enum Geo {
    static let earthRadiusMeters = 6_371_008.8

    /// Great-circle distance (haversine), in meters.
    static func distanceMeters(_ a: GeoPoint, _ b: GeoPoint) -> Double {
        let toRad = { (deg: Double) in deg * .pi / 180 }
        let dLat = toRad(b.lat - a.lat)
        let dLng = toRad(b.lng - a.lng)
        let h = pow(sin(dLat / 2), 2) + cos(toRad(a.lat)) * cos(toRad(b.lat)) * pow(sin(dLng / 2), 2)
        return 2 * earthRadiusMeters * asin(min(1, h.squareRoot()))
    }
}

/// Dropping an anchor anywhere: a circle of the chosen radius around where you stand.
enum AnchorRules {
    static let minRadiusMeters = 25.0
    static let maxRadiusMeters = 200.0
    static let defaultRadiusMeters = 25.0
    static let radiusStepMeters = 1.0
    /// An anchor reading worse than this is not trusted (the circle grows by the reading's full accuracy).
    static let maxAnchorAccuracyMeters = 65.0
    /// An anchor reading older than this is not trusted (walking, an older one could be well off).
    static let maxAnchorAgeSeconds = 10.0

    /// The radius the student picked, kept to 25-200 m in whole meters.
    static func clampedRadius(_ meters: Double) -> Double {
        let stepped = (meters / radiusStepMeters).rounded() * radiusStepMeters
        return min(max(stepped, minRadiusMeters), maxRadiusMeters)
    }

    /// GPS error right now, rounded up to a whole meter (never shown smaller than it is).
    static func wholeMargin(_ margin: Double) -> Double {
        max(0, margin).rounded(.up)
    }

    /// The error edge: the radius plus the GPS error here, in whole meters. Without walking, GPS has to put you
    /// past this line before you count as gone.
    static func errorEdgeMeters(radius: Double, margin: Double) -> Double {
        clampedRadius(radius) + wholeMargin(margin)
    }

    /// For its first minute the anchor moves onto a sharper reading, as long as you're still near it (sitting
    /// down, not walking off).
    static let settleSeconds = 60.0
    static let settleImprovementMeters = 2.0
    static let settleMinRangeMeters = 10.0

    /// Steps beyond this mean you're walking, not sitting down: no settling then.
    static let settleMaxWalkMeters = 3.0

    static func shouldSettle(anchorAccuracy: Double, estimateAccuracy: Double, metersFromAnchor: Double,
                             sessionAge: TimeInterval, walkedMeters: Double) -> Bool {
        sessionAge <= settleSeconds
            && walkedMeters <= settleMaxWalkMeters
            && estimateAccuracy + settleImprovementMeters < anchorAccuracy
            && metersFromAnchor <= max(settleMinRangeMeters, anchorAccuracy)
    }

    static func isUsableAnchor(accuracy: Double, age: TimeInterval) -> Bool {
        accuracy >= 0 && accuracy <= maxAnchorAccuracyMeters && age <= maxAnchorAgeSeconds
    }
}
