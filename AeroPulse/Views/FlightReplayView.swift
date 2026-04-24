import SwiftUI

struct FlightReplayView: View {
    let flight: FlightRecord
    let storageService: StorageService

    @AppStorage("unitSystem") private var unitSystem = "metric"
    @State private var dataPoints: [FlightDataPoint] = []
    @State private var currentIndex: Int = 0
    @State private var isPlaying = false
    @State private var playbackSpeed: Double = 10
    @State private var timer: Timer?

    @Environment(\.dismiss) private var dismiss

    private var isImperial: Bool { unitSystem == "imperial" }

    private var currentPoint: FlightDataPoint? {
        guard currentIndex < dataPoints.count else { return nil }
        return dataPoints[currentIndex]
    }

    private var trajectoryUpToCurrent: [(Double, Double)] {
        Array(dataPoints.prefix(currentIndex + 1).map { ($0.latitude, $0.longitude) })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if dataPoints.isEmpty {
                    ContentUnavailableView(
                        "No Data",
                        systemImage: "waveform.slash",
                        description: Text("This flight has no recorded data points.")
                    )
                } else {
                    VStack(spacing: 0) {
                        replayTopBar
                        Divider().background(.white.opacity(0.2))

                        RadarMapView(
                            trajectoryPoints: trajectoryUpToCurrent,
                            currentHeading: currentPoint?.heading ?? 0,
                            currentPhase: FlightPhase(rawValue: currentPoint?.phase ?? "") ?? .preflight
                        )
                        .frame(maxHeight: .infinity)

                        Divider().background(.white.opacity(0.2))
                        replayInstruments
                        Divider().background(.white.opacity(0.2))
                        replayControls
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(.white)
                }
            }
            .onAppear { loadData() }
            .onDisappear { stopPlayback() }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Top Bar

    private var replayTopBar: some View {
        HStack {
            if let point = currentPoint {
                PhaseIndicator(
                    phase: FlightPhase(rawValue: point.phase) ?? .preflight
                )
            }

            Spacer()

            if let point = currentPoint {
                Text(point.timestamp, style: .time)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
            }

            Text("\(currentIndex + 1)/\(dataPoints.count)")
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.gray)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Instruments

    private var replayInstruments: some View {
        HStack(spacing: 0) {
            GaugeView(
                title: "Speed",
                value: String(format: "%.0f", speedValue),
                unit: isImperial ? "kts" : "km/h",
                color: .green
            )

            Divider().background(.white.opacity(0.2)).frame(height: 70)

            GaugeView(
                title: "Altitude",
                value: String(format: "%.0f", (currentPoint?.altitude ?? 0) * AeroConstants.Conversion.metersToFeet),
                unit: "ft",
                color: .cyan
            )

            Divider().background(.white.opacity(0.2)).frame(height: 70)

            VerticalSpeedBar(verticalSpeed: currentPoint?.verticalSpeed ?? 0)
                .frame(maxWidth: .infinity)

            Divider().background(.white.opacity(0.2)).frame(height: 70)

            GaugeView(
                title: "Heading",
                value: String(format: "%03.0f", currentPoint?.heading ?? 0),
                unit: "\u{00B0}",
                color: .yellow
            )
        }
        .padding(.vertical, 10)
    }

    private var speedValue: Double {
        let speed = currentPoint?.speed ?? 0
        return isImperial ? speed * AeroConstants.Conversion.msToKnots : speed * AeroConstants.Conversion.msToKmh
    }

    // MARK: - Controls

    private var replayControls: some View {
        VStack(spacing: 8) {
            Slider(
                value: Binding(
                    get: { Double(currentIndex) },
                    set: { currentIndex = Int($0) }
                ),
                in: 0...Double(max(1, dataPoints.count - 1)),
                step: 1
            )
            .tint(.cyan)
            .padding(.horizontal, 16)

            HStack(spacing: 20) {
                Button {
                    currentIndex = 0
                } label: {
                    Image(systemName: "backward.end.fill")
                        .foregroundStyle(.white)
                }

                Button {
                    currentIndex = max(0, currentIndex - 10)
                } label: {
                    Image(systemName: "backward.fill")
                        .foregroundStyle(.white)
                }

                Button {
                    isPlaying ? stopPlayback() : startPlayback()
                } label: {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .foregroundStyle(.cyan)
                }

                Button {
                    currentIndex = min(dataPoints.count - 1, currentIndex + 10)
                } label: {
                    Image(systemName: "forward.fill")
                        .foregroundStyle(.white)
                }

                Button {
                    currentIndex = dataPoints.count - 1
                } label: {
                    Image(systemName: "forward.end.fill")
                        .foregroundStyle(.white)
                }

                Spacer()

                Menu {
                    ForEach([1.0, 2.0, 5.0, 10.0, 20.0, 50.0], id: \.self) { speed in
                        Button("\(Int(speed))x") {
                            playbackSpeed = speed
                            if isPlaying {
                                stopPlayback()
                                startPlayback()
                            }
                        }
                    }
                } label: {
                    Text("\(Int(playbackSpeed))x")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.orange.opacity(0.15))
                        .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 10)
    }

    // MARK: - Playback

    private func loadData() {
        dataPoints = storageService.fetchPoints(for: flight)
    }

    private func startPlayback() {
        guard !dataPoints.isEmpty else { return }
        isPlaying = true
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / playbackSpeed, repeats: true) { _ in
            DispatchQueue.main.async {
                if currentIndex < dataPoints.count - 1 {
                    currentIndex += 1
                } else {
                    stopPlayback()
                }
            }
        }
    }

    private func stopPlayback() {
        isPlaying = false
        timer?.invalidate()
        timer = nil
    }
}
