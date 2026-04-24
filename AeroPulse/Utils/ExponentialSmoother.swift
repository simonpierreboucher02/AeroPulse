import Foundation

final class ExponentialSmoother {
    private let alpha: Double
    private var value: Double?

    init(alpha: Double) {
        self.alpha = max(0, min(1, alpha))
    }

    func smooth(_ newValue: Double) -> Double {
        guard let previous = value else {
            value = newValue
            return newValue
        }
        let smoothed = alpha * newValue + (1 - alpha) * previous
        value = smoothed
        return smoothed
    }

    func reset() {
        value = nil
    }

    var current: Double { value ?? 0 }
}
