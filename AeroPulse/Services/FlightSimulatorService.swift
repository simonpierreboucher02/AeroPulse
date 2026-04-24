import Foundation
import CoreLocation
import Combine

@MainActor
final class FlightSimulatorService: ObservableObject {

    @Published var isSimulating = false

    let locationSubject = PassthroughSubject<CLLocation, Never>()

    private var timer: Timer?
    private var elapsed: TimeInterval = 0
    private var route: SimulatedRoute?

    struct SimulatedRoute {
        let departure: CLLocationCoordinate2D
        let arrival: CLLocationCoordinate2D
        let cruiseAltitude: Double
        let totalDuration: TimeInterval

        static let montrealParis = SimulatedRoute(
            departure: CLLocationCoordinate2D(latitude: 45.4706, longitude: -73.7408),
            arrival: CLLocationCoordinate2D(latitude: 49.0097, longitude: 2.5479),
            cruiseAltitude: 11_000,
            totalDuration: 3600 * 2 // compressed to 2 hours for simulation
        )

        static let newYorkLondon = SimulatedRoute(
            departure: CLLocationCoordinate2D(latitude: 40.6413, longitude: -73.7781),
            arrival: CLLocationCoordinate2D(latitude: 51.4700, longitude: -0.4543),
            cruiseAltitude: 10_500,
            totalDuration: 3600 * 2
        )

        static let shortHop = SimulatedRoute(
            departure: CLLocationCoordinate2D(latitude: 45.4706, longitude: -73.7408),
            arrival: CLLocationCoordinate2D(latitude: 46.7917, longitude: -71.3933),
            cruiseAltitude: 7_000,
            totalDuration: 1800
        )
    }

    func startSimulation(route: SimulatedRoute = .shortHop, speedMultiplier: Double = 10) {
        guard !isSimulating else { return }
        isSimulating = true
        elapsed = 0
        self.route = route

        let interval = 1.0 / speedMultiplier
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
    }

    func stopSimulation() {
        isSimulating = false
        timer?.invalidate()
        timer = nil
        route = nil
    }

    private func tick() {
        guard let route else { return }
        elapsed += 1

        if elapsed >= route.totalDuration {
            stopSimulation()
            return
        }

        let progress = elapsed / route.totalDuration
        let location = interpolateLocation(progress: progress, route: route)
        locationSubject.send(location)
    }

    private func interpolateLocation(progress: Double, route: SimulatedRoute) -> CLLocation {
        let coord = greatCircleInterpolate(
            from: route.departure,
            to: route.arrival,
            fraction: progress
        )

        let altitude = altitudeProfile(progress: progress, cruiseAlt: route.cruiseAltitude)
        let speed = speedProfile(progress: progress)
        let heading = MetricsEngine.bearing(
            lat1: coord.latitude, lon1: coord.longitude,
            lat2: route.arrival.latitude, lon2: route.arrival.longitude
        )

        let turbulence = (sin(elapsed * 0.3) * 0.5 + Double.random(in: -0.3...0.3)) * (progress > 0.1 && progress < 0.9 ? 1 : 0.1)

        return CLLocation(
            coordinate: CLLocationCoordinate2D(
                latitude: coord.latitude + turbulence * 0.00001,
                longitude: coord.longitude + turbulence * 0.00001
            ),
            altitude: altitude + turbulence * 10,
            horizontalAccuracy: 10,
            verticalAccuracy: 15,
            course: heading,
            speed: speed,
            timestamp: Date()
        )
    }

    private func greatCircleInterpolate(
        from: CLLocationCoordinate2D,
        to: CLLocationCoordinate2D,
        fraction: Double
    ) -> CLLocationCoordinate2D {
        let lat1 = from.latitude * .pi / 180
        let lon1 = from.longitude * .pi / 180
        let lat2 = to.latitude * .pi / 180
        let lon2 = to.longitude * .pi / 180

        let dLat = lat2 - lat1
        let dLon = lon2 - lon1
        let a = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        let d = 2 * atan2(sqrt(a), sqrt(1 - a))

        guard d > 1e-10 else { return from }

        let A = sin((1 - fraction) * d) / sin(d)
        let B = sin(fraction * d) / sin(d)

        let x = A * cos(lat1) * cos(lon1) + B * cos(lat2) * cos(lon2)
        let y = A * cos(lat1) * sin(lon1) + B * cos(lat2) * sin(lon2)
        let z = A * sin(lat1) + B * sin(lat2)

        let lat = atan2(z, sqrt(x * x + y * y)) * 180 / .pi
        let lon = atan2(y, x) * 180 / .pi

        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func altitudeProfile(progress: Double, cruiseAlt: Double) -> Double {
        switch progress {
        case 0..<0.05:     return progress / 0.05 * 100
        case 0.05..<0.15:  return 100 + (progress - 0.05) / 0.10 * (cruiseAlt - 100)
        case 0.15..<0.80:  return cruiseAlt
        case 0.80..<0.95:  return cruiseAlt * (1 - (progress - 0.80) / 0.15)
        default:           return max(0, cruiseAlt * (1 - progress) * 5)
        }
    }

    private func speedProfile(progress: Double) -> Double {
        switch progress {
        case 0..<0.03:     return progress / 0.03 * 80
        case 0.03..<0.10:  return 80 + (progress - 0.03) / 0.07 * 170
        case 0.10..<0.85:  return 250 + sin(progress * 20) * 5
        case 0.85..<0.95:  return 250 - (progress - 0.85) / 0.10 * 180
        default:           return max(5, 70 * (1 - progress) * 10)
        }
    }
}
