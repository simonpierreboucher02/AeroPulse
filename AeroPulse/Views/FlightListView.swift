import SwiftUI

struct FlightListView: View {
    @ObservedObject var storageService: StorageService
    @AppStorage("unitSystem") private var unitSystem = "metric"
    @State private var flights: [FlightRecord] = []
    @State private var selectedFlight: FlightRecord?

    var body: some View {
        NavigationStack {
            Group {
                if flights.isEmpty {
                    ContentUnavailableView(
                        "No Flights",
                        systemImage: "airplane.circle",
                        description: Text("Recorded flights will appear here.")
                    )
                } else {
                    List {
                        ForEach(flights, id: \.id) { flight in
                            Button {
                                selectedFlight = flight
                            } label: {
                                FlightRow(flight: flight, isImperial: unitSystem == "imperial")
                            }
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                storageService.deleteFlight(flights[index])
                            }
                            flights = storageService.fetchFlights()
                        }
                    }
                }
            }
            .navigationTitle("Flights")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                flights = storageService.fetchFlights()
            }
            .sheet(item: $selectedFlight) { flight in
                FlightReplayView(
                    flight: flight,
                    storageService: storageService
                )
            }
        }
    }
}

struct FlightRow: View {
    let flight: FlightRecord
    var isImperial: Bool = false

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(flight.startDate, style: .date)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)

                Text(flight.startDate, style: .time)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(.gray)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(flight.durationFormatted)
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundStyle(.cyan)

                HStack(spacing: 12) {
                    Label(
                        distanceLabel,
                        systemImage: "arrow.right"
                    )
                    Label(
                        String(format: "%.0f ft", flight.maxAltitudeFeet),
                        systemImage: "arrow.up"
                    )
                }
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.gray)
            }
        }
        .padding(.vertical, 4)
    }

    private var distanceLabel: String {
        if isImperial {
            return String(format: "%.1f nm", flight.totalDistance * AeroConstants.Conversion.metersToNauticalMiles)
        }
        return String(format: "%.0f km", flight.distanceKm)
    }
}
