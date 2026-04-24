import Foundation
import SwiftData

@MainActor
final class StorageService: ObservableObject {

    let modelContainer: ModelContainer
    private let modelContext: ModelContext

    @Published var activeRecord: FlightRecord?

    private var pendingPoints: [FlightDataPoint] = []
    private var batchTimer: Timer?

    init() {
        let schema = Schema([FlightRecord.self, FlightDataPoint.self])
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
        modelContext = modelContainer.mainContext
    }

    // MARK: - Flight Session

    func startNewFlight() -> FlightRecord {
        let record = FlightRecord()
        modelContext.insert(record)
        activeRecord = record
        startBatchTimer()
        return record
    }

    func endFlight() {
        flushPending()
        activeRecord?.endDate = Date()
        save()
        stopBatchTimer()
        activeRecord = nil
    }

    // MARK: - Data Points

    func addPoint(metrics: DerivedMetrics, phase: FlightPhase) {
        let point = FlightDataPoint(metrics: metrics, phase: phase)
        point.flight = activeRecord
        pendingPoints.append(point)

        if let record = activeRecord {
            record.totalDistance = metrics.totalDistance
            if metrics.altitude > record.maxAltitude {
                record.maxAltitude = metrics.altitude
            }
            if metrics.groundSpeed > record.maxSpeed {
                record.maxSpeed = metrics.groundSpeed
            }
        }
    }

    // MARK: - Queries

    func fetchFlights() -> [FlightRecord] {
        let descriptor = FetchDescriptor<FlightRecord>(
            sortBy: [SortDescriptor(\.startDate, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func fetchPoints(for flight: FlightRecord) -> [FlightDataPoint] {
        let flightID = flight.id
        let descriptor = FetchDescriptor<FlightDataPoint>(
            predicate: #Predicate { $0.flight?.id == flightID },
            sortBy: [SortDescriptor(\.timestamp)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func deleteFlight(_ flight: FlightRecord) {
        modelContext.delete(flight)
        save()
    }

    // MARK: - Compression

    func compressTrajectory(for flight: FlightRecord, epsilon: Double = 10) -> [FlightDataPoint] {
        let points = fetchPoints(for: flight)
        guard points.count > 10 else { return points }

        let coords = points.map {
            DouglasPeucker.Point2D(latitude: $0.latitude, longitude: $0.longitude)
        }
        let keptIndices = DouglasPeucker.simplify(coords, epsilon: epsilon)
        return keptIndices.map { points[$0] }
    }

    // MARK: - Batch Write

    private func startBatchTimer() {
        batchTimer = Timer.scheduledTimer(
            withTimeInterval: AeroConstants.Pipeline.batchWriteInterval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in
                self?.flushPending()
            }
        }
    }

    private func stopBatchTimer() {
        batchTimer?.invalidate()
        batchTimer = nil
    }

    private func flushPending() {
        guard !pendingPoints.isEmpty else { return }
        for point in pendingPoints {
            modelContext.insert(point)
        }
        pendingPoints.removeAll()
        save()
    }

    func flushAndSave() {
        flushPending()
    }

    func saveContext() {
        save()
    }

    private func save() {
        try? modelContext.save()
    }
}
