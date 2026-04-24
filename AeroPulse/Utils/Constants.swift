import Foundation
import CoreLocation

enum AeroConstants {

    static let earthRadius: Double = 6_371_000

    enum Smoothing {
        static let speedAlpha: Double = 0.2
        static let altitudeAlpha: Double = 0.1
        static let verticalSpeedAlpha: Double = 0.15
    }

    enum Validation {
        static let maxHorizontalAccuracy: Double = 200
        static let minAltitude: Double = -500
        static let maxAltitude: Double = 15_000
        static let maxReasonableSpeed: Double = 340 // ~Mach 1 m/s
    }

    enum Phase {
        static let taxiMaxSpeed: Double = 11.1       // 40 km/h
        static let takeoffMinSpeed: Double = 27.8    // 100 km/h
        static let takeoffMinVSpeed: Double = 2.0    // m/s
        static let climbMinVSpeed: Double = 3.0      // m/s
        static let cruiseMinAltitude: Double = 8_000 // meters
        static let cruiseVSpeedTolerance: Double = 1.0
        static let descentMaxVSpeed: Double = -2.0   // m/s
        static let landingMaxAltitude: Double = 1_000
        static let landedMaxSpeed: Double = 2.78     // 10 km/h
        static let landedConfirmSeconds: Double = 120
    }

    enum Pipeline {
        static let batchWriteInterval: TimeInterval = 5
        static let storageInterval: TimeInterval = 2
        static let turbulenceWindow: Int = 10
        static let gpsExtrapolationMaxDuration: TimeInterval = 60
    }

    enum Battery {
        static let reducedAccuracyThreshold: Float = 0.15
    }

    enum Conversion {
        static let msToKmh: Double = 3.6
        static let msToKnots: Double = 1.94384
        static let msToFtMin: Double = 196.85
        static let metersToFeet: Double = 3.28084
        static let metersToNauticalMiles: Double = 0.000539957
        static let metersToKilometers: Double = 0.001
    }
}
