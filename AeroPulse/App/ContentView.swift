import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var locationService = LocationService()
    @StateObject private var motionService = MotionService()
    @StateObject private var batteryManager = BatteryManager()
    @StateObject private var storageService = StorageService()
    @StateObject private var simulator = FlightSimulatorService()

    @Environment(\.scenePhase) private var scenePhase

    @State private var pipeline: FlightDataPipeline?
    @State private var selectedTab = 0
    @State private var showPermissionAlert = false
    @State private var simulatorBinding: AnyCancellable?

    var body: some View {
        Group {
            if let pipeline {
                TabView(selection: $selectedTab) {
                    CockpitView(
                        pipeline: pipeline,
                        batteryManager: batteryManager,
                        simulator: simulator,
                        onStartSimulation: { route in
                            startSimulation(route: route, pipeline: pipeline)
                        }
                    )
                    .tabItem {
                        Label("Cockpit", systemImage: "airplane.circle.fill")
                    }
                    .tag(0)

                    FlightListView(storageService: storageService)
                        .tabItem {
                            Label("Flights", systemImage: "list.bullet")
                        }
                        .tag(1)

                    SettingsView(
                        batteryManager: batteryManager,
                        locationService: locationService
                    )
                    .tabItem {
                        Label("Settings", systemImage: "gear")
                    }
                    .tag(2)
                }
                .tint(.cyan)
            } else {
                ProgressView("Initializing...")
                    .onAppear { initialize() }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            locationService.requestPermission()
        }
        .onChange(of: locationService.authorizationStatus) { _, status in
            if status == .denied || status == .restricted {
                showPermissionAlert = true
            }
        }
        .onChange(of: scenePhase) { _, phase in
            guard let pipeline else { return }
            if phase == .background && pipeline.isTracking {
                storageService.flushAndSave()
            }
        }
        .alert("Location Required", isPresented: $showPermissionAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("AeroPulse needs location access to track your flight. Please enable it in Settings.")
        }
    }

    private func initialize() {
        let p = FlightDataPipeline(
            locationService: locationService,
            motionService: motionService,
            batteryManager: batteryManager,
            storageService: storageService
        )
        pipeline = p
    }

    private func startSimulation(route: FlightSimulatorService.SimulatedRoute, pipeline: FlightDataPipeline) {
        pipeline.startFlight()
        simulator.startSimulation(route: route)
        simulatorBinding = simulator.locationSubject
            .receive(on: DispatchQueue.main)
            .sink { location in
                pipeline.locationService.locationSubject.send(location)
            }
    }
}
