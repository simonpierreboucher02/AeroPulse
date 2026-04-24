import Foundation
import CoreLocation
import CoreMotion

final class MetricsEngine {

    private let speedSmoother = ExponentialSmoother(alpha: AeroConstants.Smoothing.speedAlpha)
    private let altitudeSmoother = ExponentialSmoother(alpha: AeroConstants.Smoothing.altitudeAlpha)
    private let vSpeedSmoother = ExponentialSmoother(alpha: AeroConstants.Smoothing.verticalSpeedAlpha)

    private var previousLocation: CLLocation?
    private var accumulatedDistance: Double = 0
    private var accelerationBuffer: [Double] = []

    func process(sample: RawSensorSample, isExtrapolated: Bool = false) -> DerivedMetrics {
        let location = sample.location

        let smoothedAltitude = altitudeSmoother.smooth(location.altitude)

        var distanceDelta: Double = 0
        var rawSpeed = max(0, location.speed)
        var verticalSpeed: Double = 0
        var heading = location.course >= 0 ? location.course : 0

        if let prev = previousLocation {
            let dt = location.timestamp.timeIntervalSince(prev.timestamp)
            guard dt > 0, dt < 30 else {
                previousLocation = location
                return buildMetrics(
                    speed: speedSmoother.current, verticalSpeed: 0, heading: heading,
                    distanceDelta: 0, totalDistance: accumulatedDistance,
                    accelMag: 0, turbulence: computeTurbulence(),
                    location: location, altitude: smoothedAltitude,
                    isExtrapolated: isExtrapolated
                )
            }

            distanceDelta = Self.haversine(
                lat1: prev.coordinate.latitude, lon1: prev.coordinate.longitude,
                lat2: location.coordinate.latitude, lon2: location.coordinate.longitude
            )

            let maxPossibleDistance = AeroConstants.Validation.maxReasonableSpeed * dt
            if distanceDelta > maxPossibleDistance {
                previousLocation = location
                return buildMetrics(
                    speed: speedSmoother.current, verticalSpeed: vSpeedSmoother.current,
                    heading: heading, distanceDelta: 0, totalDistance: accumulatedDistance,
                    accelMag: 0, turbulence: computeTurbulence(),
                    location: location, altitude: smoothedAltitude,
                    isExtrapolated: isExtrapolated
                )
            }

            if rawSpeed < 0 || location.speedAccuracy < 0 {
                rawSpeed = distanceDelta / dt
            }

            rawSpeed = min(rawSpeed, AeroConstants.Validation.maxReasonableSpeed)

            verticalSpeed = (smoothedAltitude - prev.altitude) / dt

            if heading <= 0 {
                heading = Self.bearing(
                    lat1: prev.coordinate.latitude, lon1: prev.coordinate.longitude,
                    lat2: location.coordinate.latitude, lon2: location.coordinate.longitude
                )
            }

            accumulatedDistance += distanceDelta
        }

        let smoothedSpeed = speedSmoother.smooth(rawSpeed)
        let smoothedVSpeed = vSpeedSmoother.smooth(verticalSpeed)

        let accelMag = accelerationMagnitude(from: sample.motion)
        accelerationBuffer.append(accelMag)
        if accelerationBuffer.count > AeroConstants.Pipeline.turbulenceWindow {
            accelerationBuffer.removeFirst()
        }

        previousLocation = location

        return buildMetrics(
            speed: smoothedSpeed, verticalSpeed: smoothedVSpeed, heading: heading,
            distanceDelta: distanceDelta, totalDistance: accumulatedDistance,
            accelMag: accelMag, turbulence: computeTurbulence(),
            location: location, altitude: smoothedAltitude,
            isExtrapolated: isExtrapolated
        )
    }

    func reset() {
        previousLocation = nil
        accumulatedDistance = 0
        accelerationBuffer.removeAll()
        speedSmoother.reset()
        altitudeSmoother.reset()
        vSpeedSmoother.reset()
    }

    // MARK: - Haversine

    static func haversine(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let dLat = (lat2 - lat1) * .pi / 180
        let dLon = (lon2 - lon1) * .pi / 180
        let rLat1 = lat1 * .pi / 180
        let rLat2 = lat2 * .pi / 180

        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(rLat1) * cos(rLat2) * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return AeroConstants.earthRadius * c
    }

    // MARK: - Bearing

    static func bearing(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let rLat1 = lat1 * .pi / 180
        let rLat2 = lat2 * .pi / 180
        let dLon = (lon2 - lon1) * .pi / 180

        let y = sin(dLon) * cos(rLat2)
        let x = cos(rLat1) * sin(rLat2) - sin(rLat1) * cos(rLat2) * cos(dLon)
        let bearing = atan2(y, x) * 180 / .pi
        return (bearing + 360).truncatingRemainder(dividingBy: 360)
    }

    // MARK: - ETA

    static func estimateETA(remainingDistance: Double, currentSpeed: Double) -> TimeInterval? {
        guard currentSpeed > 5 else { return nil }
        return remainingDistance / currentSpeed
    }

    // MARK: - Private

    private func accelerationMagnitude(from motion: CMDeviceMotion?) -> Double {
        guard let accel = motion?.userAcceleration else { return 0 }
        return sqrt(accel.x * accel.x + accel.y * accel.y + accel.z * accel.z)
    }

    private func computeTurbulence() -> Double {
        guard accelerationBuffer.count >= 3 else { return 0 }
        let mean = accelerationBuffer.reduce(0, +) / Double(accelerationBuffer.count)
        let variance = accelerationBuffer.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(accelerationBuffer.count)
        return min(1.0, variance * 10)
    }

    private func buildMetrics(
        speed: Double, verticalSpeed: Double, heading: Double,
        distanceDelta: Double, totalDistance: Double,
        accelMag: Double, turbulence: Double,
        location: CLLocation, altitude: Double,
        isExtrapolated: Bool
    ) -> DerivedMetrics {
        DerivedMetrics(
            groundSpeed: speed,
            verticalSpeed: verticalSpeed,
            heading: heading,
            distanceDelta: distanceDelta,
            totalDistance: totalDistance,
            accelerationMagnitude: accelMag,
            turbulenceScore: turbulence,
            eta: nil,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            altitude: altitude,
            horizontalAccuracy: location.horizontalAccuracy,
            verticalAccuracy: location.verticalAccuracy,
            timestamp: location.timestamp,
            isExtrapolated: isExtrapolated
        )
    }
}
