import Foundation
import CoreLocation

enum DouglasPeucker {

    struct Point2D {
        let latitude: Double
        let longitude: Double
    }

    static func simplify(_ points: [Point2D], epsilon: Double) -> [Int] {
        guard points.count > 2 else {
            return Array(points.indices)
        }
        var kept = [Bool](repeating: false, count: points.count)
        kept[0] = true
        kept[points.count - 1] = true
        simplifyRange(points: points, start: 0, end: points.count - 1, epsilon: epsilon, kept: &kept)
        return kept.indices.filter { kept[$0] }
    }

    private static func simplifyRange(points: [Point2D], start: Int, end: Int, epsilon: Double, kept: inout [Bool]) {
        guard end - start > 1 else { return }

        var maxDist = 0.0
        var maxIndex = start

        let startPt = points[start]
        let endPt = points[end]

        for i in (start + 1)..<end {
            let d = perpendicularDistance(point: points[i], lineStart: startPt, lineEnd: endPt)
            if d > maxDist {
                maxDist = d
                maxIndex = i
            }
        }

        if maxDist > epsilon {
            kept[maxIndex] = true
            simplifyRange(points: points, start: start, end: maxIndex, epsilon: epsilon, kept: &kept)
            simplifyRange(points: points, start: maxIndex, end: end, epsilon: epsilon, kept: &kept)
        }
    }

    private static func perpendicularDistance(point: Point2D, lineStart: Point2D, lineEnd: Point2D) -> Double {
        let dx = lineEnd.longitude - lineStart.longitude
        let dy = lineEnd.latitude - lineStart.latitude
        let lengthSq = dx * dx + dy * dy

        guard lengthSq > 0 else {
            return MetricsEngine.haversine(
                lat1: point.latitude, lon1: point.longitude,
                lat2: lineStart.latitude, lon2: lineStart.longitude
            )
        }

        var t = ((point.longitude - lineStart.longitude) * dx + (point.latitude - lineStart.latitude) * dy) / lengthSq
        t = max(0, min(1, t))

        let projLat = lineStart.latitude + t * dy
        let projLon = lineStart.longitude + t * dx

        return MetricsEngine.haversine(
            lat1: point.latitude, lon1: point.longitude,
            lat2: projLat, lon2: projLon
        )
    }
}
