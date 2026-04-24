import Foundation
import CoreMotion
import Combine

final class MotionService: ObservableObject {

    @Published var currentMotion: CMDeviceMotion?
    @Published var isAvailable = false

    let motionSubject = PassthroughSubject<CMDeviceMotion, Never>()

    private let manager = CMMotionManager()
    private let queue = OperationQueue()
    private var isStarted = false

    init() {
        queue.name = "com.aeropulse.motion"
        queue.maxConcurrentOperationCount = 1
        isAvailable = manager.isDeviceMotionAvailable
    }

    func startTracking(interval: TimeInterval = 0.1) {
        guard manager.isDeviceMotionAvailable, !isStarted else { return }
        isStarted = true
        manager.deviceMotionUpdateInterval = interval
        manager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: queue) { [weak self] motion, _ in
            guard let motion else { return }
            DispatchQueue.main.async {
                self?.currentMotion = motion
            }
            self?.motionSubject.send(motion)
        }
    }

    func stopTracking() {
        guard isStarted else { return }
        isStarted = false
        manager.stopDeviceMotionUpdates()
    }
}
