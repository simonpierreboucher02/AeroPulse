import SwiftUI

struct GaugeView: View {
    let title: String
    let value: String
    let unit: String
    var color: Color = .green

    var body: some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.gray)
                .textCase(.uppercase)

            Text(value)
                .font(.system(size: 28, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
                .minimumScaleFactor(0.5)
                .lineLimit(1)

            Text(unit)
                .font(.system(size: 10, weight: .regular, design: .monospaced))
                .foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity)
    }
}

struct VerticalSpeedBar: View {
    let verticalSpeed: Double // m/s

    private var normalized: Double {
        max(-1, min(1, verticalSpeed / 15))
    }

    private var barColor: Color {
        if verticalSpeed > 1 { return .cyan }
        if verticalSpeed < -1 { return .orange }
        return .green
    }

    var body: some View {
        VStack(spacing: 2) {
            Text("V/S")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.gray)

            GeometryReader { geo in
                ZStack(alignment: .center) {
                    Rectangle()
                        .fill(Color.white.opacity(0.1))

                    Rectangle()
                        .fill(barColor)
                        .frame(
                            width: geo.size.width,
                            height: abs(normalized) * geo.size.height / 2
                        )
                        .offset(y: normalized > 0 ? -abs(normalized) * geo.size.height / 4 : abs(normalized) * geo.size.height / 4)

                    Rectangle()
                        .fill(.white.opacity(0.4))
                        .frame(height: 1)
                }
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .frame(width: 20, height: 60)

            Text(String(format: "%+.0f", verticalSpeed * AeroConstants.Conversion.msToFtMin))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(barColor)

            Text("ft/min")
                .font(.system(size: 8, design: .monospaced))
                .foregroundStyle(.gray)
        }
    }
}

struct PhaseIndicator: View {
    let phase: FlightPhase

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: phase.icon)
                .font(.system(size: 14))
            Text(phase.displayName)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
        }
        .foregroundStyle(phase.color)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(phase.color.opacity(0.15))
        .clipShape(Capsule())
    }
}

struct GPSStatusBadge: View {
    let status: FlightDataPipeline.GPSStatus

    private var label: String {
        switch status {
        case .active:        return "GPS OK"
        case .degraded:      return "GPS WEAK"
        case .extrapolating: return "GPS LOST - DR"
        case .lost:          return "NO GPS"
        }
    }

    private var color: Color {
        switch status {
        case .active:        return .green
        case .degraded:      return .yellow
        case .extrapolating: return .orange
        case .lost:          return .red
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.1))
        .clipShape(Capsule())
    }
}

struct TurbulenceIndicator: View {
    let score: Double

    private var label: String {
        switch score {
        case 0..<0.1:  return "SMOOTH"
        case 0.1..<0.3: return "LIGHT"
        case 0.3..<0.6: return "MODERATE"
        case 0.6..<0.8: return "SEVERE"
        default:         return "EXTREME"
        }
    }

    private var color: Color {
        switch score {
        case 0..<0.1:  return .green
        case 0.1..<0.3: return .yellow
        case 0.3..<0.6: return .orange
        default:         return .red
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<5, id: \.self) { i in
                Rectangle()
                    .fill(Double(i) / 5 < score ? color : .white.opacity(0.1))
                    .frame(width: 3, height: 6 + Double(i) * 2)
            }
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
        }
    }
}
