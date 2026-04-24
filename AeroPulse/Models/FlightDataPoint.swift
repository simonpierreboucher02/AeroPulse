import Foundation
import SwiftData

@Model
final class FlightDataPoint {
    var id: UUID
    var timestamp: Date
    var latitude: Double
    var longitude: Double
    var altitude: Double
    var speed: Double
    var course: Double
    var verticalSpeed: Double
    var heading: Double
    var phase: String
    var turbulenceScore: Double
    var horizontalAccuracy: Double
    var verticalAccuracy: Double
    var isExtrapolated: Bool

    var flight: FlightRecord?

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        latitude: Double = 0,
        longitude: Double = 0,
        altitude: Double = 0,
        speed: Double = 0,
        course: Double = 0,
        verticalSpeed: Double = 0,
        heading: Double = 0,
        phase: String = FlightPhase.preflight.rawValue,
        turbulenceScore: Double = 0,
        horizontalAccuracy: Double = 0,
        verticalAccuracy: Double = 0,
        isExtrapolated: Bool = false
    ) {
        self.id = id
        self.timestamp = timestamp
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.speed = speed
        self.course = course
        self.verticalSpeed = verticalSpeed
        self.heading = heading
        self.phase = phase
        self.turbulenceScore = turbulenceScore
        self.horizontalAccuracy = horizontalAccuracy
        self.verticalAccuracy = verticalAccuracy
        self.isExtrapolated = isExtrapolated
    }

    convenience init(metrics: DerivedMetrics, phase: FlightPhase) {
        self.init(
            timestamp: metrics.timestamp,
            latitude: metrics.latitude,
            longitude: metrics.longitude,
            altitude: metrics.altitude,
            speed: metrics.groundSpeed,
            course: metrics.heading,
            verticalSpeed: metrics.verticalSpeed,
            heading: metrics.heading,
            phase: phase.rawValue,
            turbulenceScore: metrics.turbulenceScore,
            horizontalAccuracy: metrics.horizontalAccuracy,
            verticalAccuracy: metrics.verticalAccuracy,
            isExtrapolated: metrics.isExtrapolated
        )
    }
}
