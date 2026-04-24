import SwiftUI

struct SettingsView: View {
    @ObservedObject var batteryManager: BatteryManager
    @ObservedObject var locationService: LocationService

    @AppStorage("unitSystem") private var unitSystem = "metric"
    @AppStorage("mapMode") private var mapMode = "vector"

    var body: some View {
        NavigationStack {
            List {
                Section("Units") {
                    Picker("System", selection: $unitSystem) {
                        Text("Metric (km, m)").tag("metric")
                        Text("Imperial (nm, ft)").tag("imperial")
                    }
                }

                Section("Map") {
                    Picker("Default Map Mode", selection: $mapMode) {
                        Text("Vector Radar").tag("vector")
                        Text("MapKit (needs cache)").tag("mapkit")
                    }
                }

                Section("System Status") {
                    HStack {
                        Text("Battery")
                        Spacer()
                        Text("\(Int(batteryManager.batteryLevel * 100))%")
                            .foregroundStyle(batteryManager.batteryLevel > 0.2 ? .green : .red)
                    }

                    HStack {
                        Text("Thermal State")
                        Spacer()
                        Text(thermalLabel)
                            .foregroundStyle(thermalColor)
                    }

                    HStack {
                        Text("GPS Authorization")
                        Spacer()
                        Text(authLabel)
                            .foregroundStyle(authColor)
                    }

                    HStack {
                        Text("Low Power Mode")
                        Spacer()
                        Text(batteryManager.isLowPowerMode ? "ON" : "OFF")
                            .foregroundStyle(batteryManager.isLowPowerMode ? .orange : .green)
                    }
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Engine")
                        Spacer()
                        Text("Offline-First Core")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var thermalLabel: String {
        switch batteryManager.thermalState {
        case .nominal:  return "Normal"
        case .fair:     return "Fair"
        case .serious:  return "Serious"
        case .critical: return "Critical"
        @unknown default: return "Unknown"
        }
    }

    private var thermalColor: Color {
        switch batteryManager.thermalState {
        case .nominal:  return .green
        case .fair:     return .yellow
        case .serious:  return .orange
        case .critical: return .red
        @unknown default: return .gray
        }
    }

    private var authLabel: String {
        switch locationService.authorizationStatus {
        case .authorizedAlways:     return "Always"
        case .authorizedWhenInUse:  return "When In Use"
        case .denied:               return "Denied"
        case .restricted:           return "Restricted"
        case .notDetermined:        return "Not Set"
        @unknown default:           return "Unknown"
        }
    }

    private var authColor: Color {
        switch locationService.authorizationStatus {
        case .authorizedAlways:    return .green
        case .authorizedWhenInUse: return .yellow
        case .denied:              return .red
        default:                   return .gray
        }
    }
}
