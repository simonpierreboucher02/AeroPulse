import Foundation
import CoreLocation
import CoreMotion
import Combine

@MainActor
final class FlightDataPipeline: ObservableObject {

    // MARK: - Published State

    @Published var isTracking = false
    @Published var currentMetrics: DerivedMetrics = .zero
    @Published var currentPhase: FlightPhase = .preflight
    @Published var flightDuration: TimeInterval = 0
    @Published var gpsStatus: GPSStatus = .active
    @Published var trajectoryPoints: [(Double, Double)] = []

    enum GPSStatus { case active, degraded, extrapolating, lost }

    // MARK: - Dependencies

    let locationService: LocationService
    let motionService: MotionService
    let batteryManager: BatteryManager
    let storageService: StorageService

    private let metricsEngine = MetricsEngine()
    private let phaseEngine = FlightPhaseEngine()
    private let gpsHandler = GPSFailureHandler()

    private var cancellables = Set<AnyCancellable>()
    private var flightTimer: Timer?
    private var storageTimer: Timer?
    private var extrapolationTimer: Timer?
    private var flightStart: Date?
    private var lastMotion: CMDeviceMotion?
    private var lastLocationDate: Date = .distantPast

    // MARK: - Init

    init(
        locationService: LocationService,
        motionService: MotionService,
        batteryManager: BatteryManager,
        storageService: StorageService
    ) {
        self.locationService = locationService
        self.motionService = motionService
        self.batteryManager = batteryManager
        self.storageService = storageService
        bindSensors()
        recoverOrphanedFlights()
    }

    // MARK: - Control

    func startFlight() {
        guard !isTracking else { return }
        isTracking = true
        flightStart = Date()

        metricsEngine.reset()
        phaseEngine.reset()
        gpsHandler.reset()
        trajectoryPoints.removeAll()

        _ = storageService.startNewFlight()

        locationService.startTracking()
        motionService.startTracking()

        flightTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let start = self.flightStart else { return }
                self.flightDuration = Date().timeIntervalSince(start)
            }
        }

        storageTimer = Timer.scheduledTimer(withTimeInterval: AeroConstants.Pipeline.storageInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.persistCurrentPoint()
            }
        }
    }

    func stopFlight() {
        guard isTracking else { return }
        isTracking = false

        locationService.stopTracking()
        motionService.stopTracking()
        flightTimer?.invalidate()
        storageTimer?.invalidate()
        extrapolationTimer?.invalidate()
        flightTimer = nil
        storageTimer = nil
        extrapolationTimer = nil

        persistCurrentPoint()
        storageService.endFlight()
        gpsStatus = .active
    }

    // MARK: - Sensor Binding

    private func bindSensors() {
        motionService.motionSubject
            .receive(on: DispatchQueue.main)
            .sink { [weak self] motion in
                self?.lastMotion = motion
            }
            .store(in: &cancellables)

        locationService.locationSubject
            .receive(on: DispatchQueue.main)
            .sink { [weak self] location in
                self?.lastLocationDate = Date()
                self?.processLocation(location, isExtrapolated: false)
            }
            .store(in: &cancellables)

        batteryManager.$batteryLevel
            .removeDuplicates()
            .sink { [weak self] _ in
                guard let self else { return }
                if self.batteryManager.shouldReduceAccuracy {
                    self.locationService.reduceAccuracy()
                } else {
                    self.locationService.restoreAccuracy()
                }
            }
            .store(in: &cancellables)

        locationService.$isReceivingUpdates
            .removeDuplicates()
            .sink { [weak self] receiving in
                guard let self, self.isTracking else { return }
                if !receiving {
                    self.startExtrapolation()
                } else {
                    self.stopExtrapolation()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Processing

    private func processLocation(_ location: CLLocation, isExtrapolated: Bool) {
        guard isTracking else { return }

        if !isExtrapolated && !validate(location) {
            gpsStatus = .degraded
            return
        }

        let sample = RawSensorSample(
            location: location,
            motion: lastMotion,
            timestamp: location.timestamp
        )

        let metrics = metricsEngine.process(sample: sample, isExtrapolated: isExtrapolated)
        let phase = phaseEngine.update(
            speed: metrics.groundSpeed,
            altitude: metrics.altitude,
            verticalSpeed: metrics.verticalSpeed
        )

        currentMetrics = metrics
        currentPhase = phase
        gpsStatus = isExtrapolated ? .extrapolating : .active

        if !isExtrapolated {
            gpsHandler.updateValid(
                location: location,
                speed: metrics.groundSpeed,
                heading: metrics.heading
            )
        }

        trajectoryPoints.append((metrics.latitude, metrics.longitude))
        if trajectoryPoints.count > 5000 {
            trajectoryPoints.removeFirst(trajectoryPoints.count - 5000)
        }
    }

    private func validate(_ location: CLLocation) -> Bool {
        guard location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= AeroConstants.Validation.maxHorizontalAccuracy else {
            return false
        }
        guard location.altitude >= AeroConstants.Validation.minAltitude,
              location.altitude <= AeroConstants.Validation.maxAltitude else {
            return false
        }
        guard location.speed >= 0 || location.speed == -1 else {
            return false
        }
        return true
    }

    private func persistCurrentPoint() {
        guard isTracking else { return }
        storageService.addPoint(metrics: currentMetrics, phase: currentPhase)
    }

    // MARK: - GPS Extrapolation

    private func startExtrapolation() {
        guard isTracking, extrapolationTimer == nil else { return }
        gpsStatus = .extrapolating

        extrapolationTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self else { timer.invalidate(); return }
                guard self.isTracking else {
                    self.stopExtrapolation()
                    return
                }
                if self.gpsHandler.isExtrapolationExpired {
                    self.gpsStatus = .lost
                    self.stopExtrapolation()
                    return
                }
                if let extrapolated = self.gpsHandler.extrapolate(at: Date()) {
                    self.processLocation(extrapolated, isExtrapolated: true)
                }
            }
        }
    }

    private func stopExtrapolation() {
        extrapolationTimer?.invalidate()
        extrapolationTimer = nil
    }

    // MARK: - Crash Recovery

    private func recoverOrphanedFlights() {
        let flights = storageService.fetchFlights()
        for flight in flights where flight.endDate == nil {
            flight.endDate = flight.dataPoints.last?.timestamp ?? flight.startDate
            storageService.saveContext()
        }
    }
}
