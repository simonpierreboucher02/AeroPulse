import Foundation
import UIKit
import Combine

final class BatteryManager: ObservableObject {

    @Published var batteryLevel: Float = 1.0
    @Published var batteryState: UIDevice.BatteryState = .unknown
    @Published var thermalState: ProcessInfo.ThermalState = .nominal
    @Published var isLowPowerMode = false

    private var cancellables = Set<AnyCancellable>()
    private var timer: Timer?

    init() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        update()

        NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)
            .sink { [weak self] _ in self?.update() }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)
            .sink { [weak self] _ in self?.update() }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)
            .sink { [weak self] _ in self?.update() }
            .store(in: &cancellables)

        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.update()
        }
    }

    deinit {
        timer?.invalidate()
    }

    var shouldReduceAccuracy: Bool {
        batteryLevel < AeroConstants.Battery.reducedAccuracyThreshold
            || thermalState == .critical
            || thermalState == .serious
    }

    private func update() {
        let level = UIDevice.current.batteryLevel
        batteryLevel = level < 0 ? 1.0 : level
        batteryState = UIDevice.current.batteryState
        thermalState = ProcessInfo.processInfo.thermalState
        isLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
    }
}
