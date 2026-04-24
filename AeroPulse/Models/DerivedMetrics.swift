import Foundation

struct DerivedMetrics {
    let groundSpeed: Double        // m/s
    let verticalSpeed: Double      // m/s
    let heading: Double            // degrees 0–360
    let distanceDelta: Double      // meters since last point
    let totalDistance: Double       // meters cumulative
    let accelerationMagnitude: Double
    let turbulenceScore: Double    // 0.0 – 1.0
    let eta: TimeInterval?         // seconds to destination (nil if unknown)
    let latitude: Double
    let longitude: Double
    let altitude: Double
    let horizontalAccuracy: Double
    let verticalAccuracy: Double
    let timestamp: Date
    let isExtrapolated: Bool

    var groundSpeedKmh: Double { groundSpeed * AeroConstants.Conversion.msToKmh }
    var groundSpeedKnots: Double { groundSpeed * AeroConstants.Conversion.msToKnots }
    var verticalSpeedFtMin: Double { verticalSpeed * AeroConstants.Conversion.msToFtMin }
    var altitudeFeet: Double { altitude * AeroConstants.Conversion.metersToFeet }
    var distanceKm: Double { totalDistance * AeroConstants.Conversion.metersToKilometers }
    var distanceNm: Double { totalDistance * AeroConstants.Conversion.metersToNauticalMiles }

    static let zero = DerivedMetrics(
        groundSpeed: 0, verticalSpeed: 0, heading: 0,
        distanceDelta: 0, totalDistance: 0,
        accelerationMagnitude: 0, turbulenceScore: 0, eta: nil,
        latitude: 0, longitude: 0, altitude: 0,
        horizontalAccuracy: 0, verticalAccuracy: 0,
        timestamp: .now, isExtrapolated: false
    )
}
