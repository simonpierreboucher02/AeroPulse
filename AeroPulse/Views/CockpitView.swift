import SwiftUI

struct CockpitView: View {
    @ObservedObject var pipeline: FlightDataPipeline
    @ObservedObject var batteryManager: BatteryManager
    @ObservedObject var simulator: FlightSimulatorService
    var onStartSimulation: (FlightSimulatorService.SimulatedRoute) -> Void

    @AppStorage("unitSystem") private var unitSystem = "metric"
    @State private var showSimControls = false

    private var metrics: DerivedMetrics { pipeline.currentMetrics }
    private var isImperial: Bool { unitSystem == "imperial" }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                Divider().background(.white.opacity(0.2))
                mapSection
                Divider().background(.white.opacity(0.2))
                instrumentPanel
                Divider().background(.white.opacity(0.2))
                bottomControls
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            PhaseIndicator(phase: pipeline.currentPhase)

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(formatDuration(pipeline.flightDuration))
                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)

                if let eta = metrics.eta {
                    Text("ETA \(formatDuration(eta))")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.cyan)
                }
            }

            VStack(spacing: 2) {
                GPSStatusBadge(status: pipeline.gpsStatus)
                BatteryBadge(level: batteryManager.batteryLevel)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.black)
    }

    // MARK: - Map

    private var mapSection: some View {
        RadarMapView(
            trajectoryPoints: pipeline.trajectoryPoints,
            currentHeading: metrics.heading,
            currentPhase: pipeline.currentPhase
        )
        .frame(maxHeight: .infinity)
    }

    // MARK: - Instruments

    private var instrumentPanel: some View {
        HStack(spacing: 0) {
            GaugeView(
                title: "Speed",
                value: String(format: "%.0f", isImperial ? metrics.groundSpeedKnots : metrics.groundSpeedKmh),
                unit: isImperial ? "kts" : "km/h",
                color: .green
            )

            Divider().background(.white.opacity(0.2)).frame(height: 70)

            GaugeView(
                title: "Altitude",
                value: String(format: "%.0f", metrics.altitudeFeet),
                unit: "ft",
                color: .cyan
            )

            Divider().background(.white.opacity(0.2)).frame(height: 70)

            VerticalSpeedBar(verticalSpeed: metrics.verticalSpeed)
                .frame(maxWidth: .infinity)

            Divider().background(.white.opacity(0.2)).frame(height: 70)

            GaugeView(
                title: "Distance",
                value: String(format: "%.1f", isImperial ? metrics.distanceNm : metrics.distanceKm),
                unit: isImperial ? "nm" : "km",
                color: .white
            )

            Divider().background(.white.opacity(0.2)).frame(height: 70)

            GaugeView(
                title: "Heading",
                value: String(format: "%03.0f", metrics.heading),
                unit: "\u{00B0}",
                color: .yellow
            )
        }
        .padding(.vertical, 10)
        .background(Color.black)
    }

    // MARK: - Bottom Controls

    private var bottomControls: some View {
        HStack(spacing: 16) {
            TurbulenceIndicator(score: metrics.turbulenceScore)

            Spacer()

            if !pipeline.isTracking {
                Button {
                    pipeline.startFlight()
                } label: {
                    Label("START", systemImage: "play.fill")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(.green)
                        .clipShape(Capsule())
                }

                Button {
                    showSimControls = true
                } label: {
                    Image(systemName: "gamecontroller")
                        .font(.system(size: 16))
                        .foregroundStyle(.orange)
                        .padding(10)
                        .background(.orange.opacity(0.15))
                        .clipShape(Circle())
                }
                .sheet(isPresented: $showSimControls) {
                    SimulatorSheet(
                        isTracking: pipeline.isTracking,
                        onSelectRoute: { route in
                            onStartSimulation(route)
                            showSimControls = false
                        }
                    )
                }
            } else {
                Button {
                    pipeline.stopFlight()
                    simulator.stopSimulation()
                } label: {
                    Label("STOP", systemImage: "stop.fill")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(.red)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.black)
    }

    private func formatDuration(_ interval: TimeInterval) -> String {
        let h = Int(interval) / 3600
        let m = (Int(interval) % 3600) / 60
        let s = Int(interval) % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }
}

// MARK: - Battery Badge

struct BatteryBadge: View {
    let level: Float

    private var color: Color {
        if level > 0.5 { return .green }
        if level > 0.2 { return .yellow }
        return .red
    }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: batteryIcon)
                .font(.system(size: 10))
            Text("\(Int(level * 100))%")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
        }
        .foregroundStyle(color)
    }

    private var batteryIcon: String {
        if level > 0.75 { return "battery.100" }
        if level > 0.5 { return "battery.75" }
        if level > 0.25 { return "battery.50" }
        return "battery.25"
    }
}

// MARK: - Simulator Sheet

struct SimulatorSheet: View {
    let isTracking: Bool
    let onSelectRoute: (FlightSimulatorService.SimulatedRoute) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Routes") {
                    routeButton("Montreal - Quebec (Short)", route: .shortHop)
                    routeButton("Montreal - Paris", route: .montrealParis)
                    routeButton("New York - London", route: .newYorkLondon)
                }

                Section("Info") {
                    Text("Le simulateur génère des données GPS réalistes pour tester l'app sans voler.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Simulateur")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private func routeButton(_ title: String, route: FlightSimulatorService.SimulatedRoute) -> some View {
        Button {
            onSelectRoute(route)
        } label: {
            Label(title, systemImage: "airplane.departure")
        }
        .disabled(isTracking)
    }
}
