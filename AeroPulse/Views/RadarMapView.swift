import SwiftUI
import MapKit

struct RadarMapView: View {
    let trajectoryPoints: [(Double, Double)]
    let currentHeading: Double
    let currentPhase: FlightPhase
    @AppStorage("mapMode") private var mapMode = "vector"

    var body: some View {
        ZStack {
            if mapMode == "mapkit" {
                MapKitTrajectoryView(
                    trajectoryPoints: trajectoryPoints,
                    heading: currentHeading
                )
            } else {
                VectorRadarView(
                    trajectoryPoints: trajectoryPoints,
                    heading: currentHeading,
                    phase: currentPhase
                )
            }

            VStack {
                HStack {
                    Spacer()
                    Button {
                        mapMode = mapMode == "vector" ? "mapkit" : "vector"
                    } label: {
                        Image(systemName: mapMode == "mapkit" ? "square.grid.3x3" : "map")
                            .font(.system(size: 12))
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    .padding(8)
                }
                Spacer()
            }
        }
    }
}

// MARK: - Offline Vector Radar (Fallback)

struct VectorRadarView: View {
    let trajectoryPoints: [(Double, Double)]
    let heading: Double
    let phase: FlightPhase

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black

                GridPattern(size: geo.size)
                    .stroke(Color.green.opacity(0.1), lineWidth: 0.5)

                if trajectoryPoints.count >= 2 {
                    TrajectoryPath(
                        points: trajectoryPoints,
                        size: geo.size
                    )
                    .stroke(
                        LinearGradient(
                            colors: [phase.color.opacity(0.3), phase.color],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                    )
                }

                AirplaneIcon(heading: heading)
                    .position(
                        aircraftPosition(in: geo.size)
                    )

                CompassRose()
                    .position(x: geo.size.width - 40, y: geo.size.height - 40)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func aircraftPosition(in size: CGSize) -> CGPoint {
        guard let last = trajectoryPoints.last else {
            return CGPoint(x: size.width / 2, y: size.height / 2)
        }
        let projected = projectPoints([(last.0, last.1)], in: size)
        return projected.first ?? CGPoint(x: size.width / 2, y: size.height / 2)
    }

    private func projectPoints(_ points: [(Double, Double)], in size: CGSize) -> [CGPoint] {
        guard let firstPt = trajectoryPoints.first, trajectoryPoints.count >= 2 else { return [] }

        var minLat = firstPt.0, maxLat = firstPt.0
        var minLon = firstPt.1, maxLon = firstPt.1

        for p in trajectoryPoints {
            minLat = min(minLat, p.0); maxLat = max(maxLat, p.0)
            minLon = min(minLon, p.1); maxLon = max(maxLon, p.1)
        }

        let latRange = max(maxLat - minLat, 0.001)
        let lonRange = max(maxLon - minLon, 0.001)
        let padding = 0.15
        let centerLat = (minLat + maxLat) / 2
        let centerLon = (minLon + maxLon) / 2
        let range = max(latRange, lonRange) * (1 + padding * 2)

        return points.map { lat, lon in
            let x = ((lon - centerLon) / range + 0.5) * size.width
            let y = (0.5 - (lat - centerLat) / range) * size.height
            return CGPoint(x: x, y: y)
        }
    }
}

struct GridPattern: Shape {
    let size: CGSize

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let spacing: CGFloat = 40

        for x in stride(from: 0, through: rect.width, by: spacing) {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
        }
        for y in stride(from: 0, through: rect.height, by: spacing) {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
        }
        return path
    }
}

struct TrajectoryPath: Shape {
    let points: [(Double, Double)]
    let size: CGSize

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let projected = projectToScreen(points, in: rect.size)
        guard let first = projected.first else { return path }
        path.move(to: first)
        for pt in projected.dropFirst() {
            path.addLine(to: pt)
        }
        return path
    }

    private func projectToScreen(_ points: [(Double, Double)], in size: CGSize) -> [CGPoint] {
        guard points.count >= 2 else { return [] }

        var minLat = points[0].0, maxLat = points[0].0
        var minLon = points[0].1, maxLon = points[0].1

        for p in points {
            minLat = min(minLat, p.0); maxLat = max(maxLat, p.0)
            minLon = min(minLon, p.1); maxLon = max(maxLon, p.1)
        }

        let centerLat = (minLat + maxLat) / 2
        let centerLon = (minLon + maxLon) / 2
        let range = max(maxLat - minLat, maxLon - minLon, 0.001) * 1.3

        return points.map { lat, lon in
            let x = ((lon - centerLon) / range + 0.5) * size.width
            let y = (0.5 - (lat - centerLat) / range) * size.height
            return CGPoint(x: x, y: y)
        }
    }
}

struct AirplaneIcon: View {
    let heading: Double

    var body: some View {
        Image(systemName: "airplane")
            .font(.system(size: 24, weight: .bold))
            .foregroundStyle(.white)
            .shadow(color: .cyan, radius: 6)
            .rotationEffect(.degrees(heading - 90))
    }
}

struct CompassRose: View {
    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.2), lineWidth: 1)
                .frame(width: 50, height: 50)

            ForEach(["N", "E", "S", "W"], id: \.self) { dir in
                Text(dir)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(dir == "N" ? .red : .white.opacity(0.5))
                    .offset(y: -20)
                    .rotationEffect(.degrees(directionAngle(dir)))
            }
        }
    }

    private func directionAngle(_ dir: String) -> Double {
        switch dir {
        case "N": return 0
        case "E": return 90
        case "S": return 180
        case "W": return 270
        default: return 0
        }
    }
}

// MARK: - MapKit View

struct MapKitTrajectoryView: UIViewRepresentable {
    let trajectoryPoints: [(Double, Double)]
    let heading: Double

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.mapType = .satellite
        map.isRotateEnabled = true
        map.showsUserLocation = false
        map.overrideUserInterfaceStyle = .dark
        map.delegate = context.coordinator
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        guard trajectoryPoints.count >= 2 else { return }

        let coords = trajectoryPoints.map {
            CLLocationCoordinate2D(latitude: $0.0, longitude: $0.1)
        }

        let coordinator = context.coordinator
        let needsFullRedraw = abs(coords.count - coordinator.lastPointCount) > 50
            || coordinator.lastPointCount == 0

        if needsFullRedraw {
            map.removeOverlays(map.overlays)
            let polyline = MKPolyline(coordinates: coords, count: coords.count)
            map.addOverlay(polyline)
            coordinator.lastPointCount = coords.count
        }

        if let last = coords.last {
            map.removeAnnotations(map.annotations)
            let annotation = MKPointAnnotation()
            annotation.coordinate = last
            map.addAnnotation(annotation)

            let region = MKCoordinateRegion(
                center: last,
                span: MKCoordinateSpan(latitudeDelta: 0.5, longitudeDelta: 0.5)
            )
            map.setRegion(region, animated: true)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    class Coordinator: NSObject, MKMapViewDelegate {
        var lastPointCount = 0

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline {
                let r = MKPolylineRenderer(polyline: polyline)
                r.strokeColor = .cyan
                r.lineWidth = 3
                return r
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}
