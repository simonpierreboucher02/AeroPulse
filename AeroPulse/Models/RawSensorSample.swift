import Foundation
import CoreLocation
import CoreMotion

struct RawSensorSample {
    let location: CLLocation
    let motion: CMDeviceMotion?
    let timestamp: Date

    init(location: CLLocation, motion: CMDeviceMotion? = nil, timestamp: Date? = nil) {
        self.location = location
        self.motion = motion
        self.timestamp = timestamp ?? location.timestamp
    }
}
