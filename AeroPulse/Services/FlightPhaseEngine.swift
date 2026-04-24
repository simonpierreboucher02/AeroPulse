import Foundation

final class FlightPhaseEngine: ObservableObject {

    @Published private(set) var currentPhase: FlightPhase = .preflight

    private var lowSpeedStart: Date?
    private var phaseHistory: [(FlightPhase, Date)] = []

    func update(speed: Double, altitude: Double, verticalSpeed: Double) -> FlightPhase {
        let speedKmh = speed * AeroConstants.Conversion.msToKmh
        let newPhase = determinePhase(speedKmh: speedKmh, altitude: altitude, verticalSpeed: verticalSpeed)

        if newPhase != currentPhase {
            phaseHistory.append((currentPhase, Date()))
            currentPhase = newPhase
        }

        return currentPhase
    }

    func reset() {
        currentPhase = .preflight
        lowSpeedStart = nil
        phaseHistory.removeAll()
    }

    private func determinePhase(speedKmh: Double, altitude: Double, verticalSpeed: Double) -> FlightPhase {
        switch currentPhase {
        case .preflight:
            if speedKmh > 5 {
                return .taxi
            }
            return .preflight

        case .taxi:
            if speedKmh > AeroConstants.Phase.takeoffMinSpeed * AeroConstants.Conversion.msToKmh
                && verticalSpeed > AeroConstants.Phase.takeoffMinVSpeed {
                return .takeoff
            }
            if speedKmh < 2 {
                return .preflight
            }
            return .taxi

        case .takeoff:
            if verticalSpeed > AeroConstants.Phase.climbMinVSpeed {
                return .climb
            }
            if speedKmh < AeroConstants.Phase.taxiMaxSpeed * AeroConstants.Conversion.msToKmh {
                return .taxi
            }
            return .takeoff

        case .climb:
            if altitude > AeroConstants.Phase.cruiseMinAltitude
                && abs(verticalSpeed) < AeroConstants.Phase.cruiseVSpeedTolerance {
                return .cruise
            }
            if verticalSpeed < AeroConstants.Phase.descentMaxVSpeed {
                return .descent
            }
            return .climb

        case .cruise:
            if verticalSpeed < AeroConstants.Phase.descentMaxVSpeed {
                return .descent
            }
            if verticalSpeed > AeroConstants.Phase.climbMinVSpeed {
                return .climb
            }
            return .cruise

        case .descent:
            if altitude < AeroConstants.Phase.landingMaxAltitude
                && speedKmh < AeroConstants.Phase.takeoffMinSpeed * AeroConstants.Conversion.msToKmh {
                return .landing
            }
            if verticalSpeed > AeroConstants.Phase.climbMinVSpeed {
                return .climb
            }
            if abs(verticalSpeed) < AeroConstants.Phase.cruiseVSpeedTolerance
                && altitude > AeroConstants.Phase.cruiseMinAltitude {
                return .cruise
            }
            return .descent

        case .landing:
            if speedKmh < AeroConstants.Phase.landedMaxSpeed * AeroConstants.Conversion.msToKmh {
                if lowSpeedStart == nil {
                    lowSpeedStart = Date()
                } else if Date().timeIntervalSince(lowSpeedStart!) >= AeroConstants.Phase.landedConfirmSeconds {
                    lowSpeedStart = nil
                    return .landed
                }
            } else {
                lowSpeedStart = nil
            }
            if verticalSpeed > AeroConstants.Phase.climbMinVSpeed {
                lowSpeedStart = nil
                return .climb
            }
            return .landing

        case .landed:
            if speedKmh > AeroConstants.Phase.taxiMaxSpeed * AeroConstants.Conversion.msToKmh {
                return .taxi
            }
            return .landed
        }
    }
}
