import Foundation
import CoreLocation

final class GPSFailureHandler {

    private var lastValidLocation: CLLocation?
    private var lastValidSpeed: Double = 0
    private var lastValidHeading: Double = 0
    private var extrapolationStart: Date?

    var isExtrapolating: Bool {
        extrapolationStart != nil
    }

    var extrapolationDuration: TimeInterval {
        guard let start = extrapolationStart else { return 0 }
        return Date().timeIntervalSince(start)
    }

    var isExtrapolationExpired: Bool {
        extrapolationDuration > AeroConstants.Pipeline.gpsExtrapolationMaxDuration
    }

    func updateValid(location: CLLocation, speed: Double, heading: Double) {
        lastValidLocation = location
        lastValidSpeed = speed
        lastValidHeading = heading
        extrapolationStart = nil
    }

    func extrapolate(at timestamp: Date) -> CLLocation? {
        guard let last = lastValidLocation, !isExtrapolationExpired else { return nil }

        if extrapolationStart == nil {
            extrapolationStart = timestamp
        }

        let dt = timestamp.timeIntervalSince(last.timestamp)
        guard dt > 0 else { return last }

        let headingRad = lastValidHeading * .pi / 180
        let distance = lastValidSpeed * dt

        let latDelta = (distance * cos(headingRad)) / AeroConstants.earthRadius * (180 / .pi)
        let lonDelta = (distance * sin(headingRad)) / (AeroConstants.earthRadius * cos(last.coordinate.latitude * .pi / 180)) * (180 / .pi)

        let newLat = last.coordinate.latitude + latDelta
        let newLon = last.coordinate.longitude + lonDelta

        return CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: newLat, longitude: newLon),
            altitude: last.altitude,
            horizontalAccuracy: -1,
            verticalAccuracy: -1,
            course: lastValidHeading,
            speed: lastValidSpeed,
            timestamp: timestamp
        )
    }

    func reset() {
        lastValidLocation = nil
        lastValidSpeed = 0
        lastValidHeading = 0
        extrapolationStart = nil
    }
}
