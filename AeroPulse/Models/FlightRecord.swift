import Foundation
import SwiftData

@Model
final class FlightRecord {
    var id: UUID
    var startDate: Date
    var endDate: Date?
    var totalDistance: Double
    var maxAltitude: Double
    var maxSpeed: Double
    var notes: String

    @Relationship(deleteRule: .cascade, inverse: \FlightDataPoint.flight)
    var dataPoints: [FlightDataPoint]

    init(
        id: UUID = UUID(),
        startDate: Date = Date(),
        endDate: Date? = nil,
        totalDistance: Double = 0,
        maxAltitude: Double = 0,
        maxSpeed: Double = 0,
        notes: String = ""
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.totalDistance = totalDistance
        self.maxAltitude = maxAltitude
        self.maxSpeed = maxSpeed
        self.notes = notes
        self.dataPoints = []
    }

    var duration: TimeInterval {
        (endDate ?? Date()).timeIntervalSince(startDate)
    }

    var durationFormatted: String {
        let h = Int(duration) / 3600
        let m = (Int(duration) % 3600) / 60
        let s = Int(duration) % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    var distanceKm: Double {
        totalDistance * AeroConstants.Conversion.metersToKilometers
    }

    var maxSpeedKmh: Double {
        maxSpeed * AeroConstants.Conversion.msToKmh
    }

    var maxAltitudeFeet: Double {
        maxAltitude * AeroConstants.Conversion.metersToFeet
    }
}
