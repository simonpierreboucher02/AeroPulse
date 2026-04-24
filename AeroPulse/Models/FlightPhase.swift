import SwiftUI

enum FlightPhase: String, Codable, CaseIterable, Identifiable {
    case preflight
    case taxi
    case takeoff
    case climb
    case cruise
    case descent
    case landing
    case landed

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .preflight: return "PRE-FLIGHT"
        case .taxi:      return "TAXI"
        case .takeoff:   return "TAKEOFF"
        case .climb:     return "CLIMB"
        case .cruise:    return "CRUISE"
        case .descent:   return "DESCENT"
        case .landing:   return "LANDING"
        case .landed:    return "LANDED"
        }
    }

    var color: Color {
        switch self {
        case .preflight: return .gray
        case .taxi:      return .yellow
        case .takeoff:   return .orange
        case .climb:     return .cyan
        case .cruise:    return .green
        case .descent:   return .blue
        case .landing:   return .purple
        case .landed:    return .gray
        }
    }

    var icon: String {
        switch self {
        case .preflight: return "airplane.circle"
        case .taxi:      return "arrow.right"
        case .takeoff:   return "airplane.departure"
        case .climb:     return "arrow.up.right"
        case .cruise:    return "airplane"
        case .descent:   return "arrow.down.right"
        case .landing:   return "airplane.arrival"
        case .landed:    return "checkmark.circle"
        }
    }
}
