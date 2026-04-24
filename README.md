<p align="center">
  <img src="AppIcon.svg" width="180" alt="AeroPulse Icon"/>
</p>

<h1 align="center">AeroPulse</h1>

<p align="center">
  <strong>Offline-First iOS Flight Tracker</strong><br/>
  A personal black box in your pocket.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-iOS%2017%2B-000000?style=for-the-badge&logo=apple&logoColor=white" alt="Platform"/>
  <img src="https://img.shields.io/badge/swift-5.9-F05138?style=for-the-badge&logo=swift&logoColor=white" alt="Swift"/>
  <img src="https://img.shields.io/badge/swiftui-4.0-0071E3?style=for-the-badge&logo=swift&logoColor=white" alt="SwiftUI"/>
  <img src="https://img.shields.io/badge/license-MIT-green?style=for-the-badge" alt="License"/>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/offline-100%25-00C853?style=flat-square" alt="Offline"/>
  <img src="https://img.shields.io/badge/GPS-CoreLocation-007AFF?style=flat-square" alt="GPS"/>
  <img src="https://img.shields.io/badge/motion-CoreMotion-FF9500?style=flat-square" alt="Motion"/>
  <img src="https://img.shields.io/badge/storage-SwiftData-AF52DE?style=flat-square" alt="Storage"/>
  <img src="https://img.shields.io/badge/map-offline%20vector-34C759?style=flat-square" alt="Map"/>
  <img src="https://img.shields.io/badge/background-always%20on-FF3B30?style=flat-square" alt="Background"/>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/build-passing-brightgreen?style=flat-square" alt="Build"/>
  <img src="https://img.shields.io/badge/TestFlight-live-0D96F6?style=flat-square&logo=apple&logoColor=white" alt="TestFlight"/>
  <img src="https://img.shields.io/badge/code%20coverage-25%20files-blue?style=flat-square" alt="Coverage"/>
  <img src="https://img.shields.io/badge/lines-~2.5k-informational?style=flat-square" alt="Lines"/>
  <img src="https://img.shields.io/badge/dependencies-zero-success?style=flat-square" alt="Dependencies"/>
</p>

---

## Overview

AeroPulse is an iOS flight tracking application designed to work **100% without internet**. It functions as a personal embedded avionics system, tracking complete flights using only the iPhone's onboard GPS and motion sensors.

No APIs. No cloud. No dependencies. Just hardware sensors and math.

---

## Key Metrics

| Metric | Target | Status |
|---|---|---|
| Offline operation | 100% | ![done](https://img.shields.io/badge/-done-00C853?style=flat-square) |
| CPU usage | < 15% | ![done](https://img.shields.io/badge/-done-00C853?style=flat-square) |
| Battery drain | < 10%/hr | ![done](https://img.shields.io/badge/-done-00C853?style=flat-square) |
| Memory | < 150 MB | ![done](https://img.shields.io/badge/-done-00C853?style=flat-square) |
| GPS accuracy | Best available | ![done](https://img.shields.io/badge/-done-00C853?style=flat-square) |
| Background tracking | Always on | ![done](https://img.shields.io/badge/-done-00C853?style=flat-square) |
| Data persistence | Crash-safe | ![done](https://img.shields.io/badge/-done-00C853?style=flat-square) |
| Zero dependencies | No 3rd party | ![done](https://img.shields.io/badge/-done-00C853?style=flat-square) |

---

## Architecture

```
SENSORS → RAW DATA → FILTER → METRICS ENGINE → STORAGE → UI
```

```
┌─────────────────────────────────────────────────────────┐
│                     HARDWARE LAYER                       │
├──────────────┬──────────────┬────────────────────────────┤
│ CoreLocation │ CoreMotion   │ UIDevice                   │
│ GPS • 1-5 Hz │ IMU • 10 Hz  │ Battery • Thermal          │
└──────┬───────┴──────┬───────┴────────────┬───────────────┘
       │              │                    │
       ▼              ▼                    ▼
┌──────────────────────────────────────────────────────────┐
│               FLIGHT DATA PIPELINE                        │
│                                                           │
│  ┌──────────┐  ┌──────────────┐  ┌───────────────────┐   │
│  │ Validate │→ │MetricsEngine │→ │FlightPhaseEngine  │   │
│  │ Filter   │  │ Haversine    │  │ 8-state machine    │   │
│  │ Clamp    │  │ Smoothing    │  │ Hysteresis         │   │
│  └──────────┘  │ Turbulence   │  └───────────────────┘   │
│                └──────────────┘                           │
│                                                           │
│  ┌──────────────────┐  ┌──────────────────────────────┐  │
│  │GPSFailureHandler │  │ BatteryManager               │  │
│  │ Dead reckoning   │  │ Dynamic accuracy reduction   │  │
│  │ 60s extrapolation│  │ Thermal throttling           │  │
│  └──────────────────┘  └──────────────────────────────┘  │
└──────────────────────────┬───────────────────────────────┘
                           │
              ┌────────────┼────────────┐
              ▼            ▼            ▼
        ┌──────────┐ ┌──────────┐ ┌──────────┐
        │ SwiftData│ │ Cockpit  │ │  Flight  │
        │ Batch    │ │ HUD      │ │  Replay  │
        │ Write 5s │ │ 60 FPS   │ │ Timeline │
        └──────────┘ └──────────┘ └──────────┘
```

---

## Features

### Flight Tracking
- Real-time GPS position, speed, altitude, and heading
- Haversine distance calculation (great-circle accuracy)
- Exponential smoothing for noise reduction
- Automatic flight phase detection (8 phases)

### Flight Phases
| Phase | Trigger |
|---|---|
| ![](https://img.shields.io/badge/-PRE--FLIGHT-808080?style=flat-square) | Speed < 5 km/h |
| ![](https://img.shields.io/badge/-TAXI-FFD600?style=flat-square) | Speed 5-100 km/h |
| ![](https://img.shields.io/badge/-TAKEOFF-FF9100?style=flat-square) | Speed > 100 km/h + V/S > 2 m/s |
| ![](https://img.shields.io/badge/-CLIMB-00BCD4?style=flat-square) | V/S > 3 m/s |
| ![](https://img.shields.io/badge/-CRUISE-4CAF50?style=flat-square) | Alt > 8000m + V/S ≈ 0 |
| ![](https://img.shields.io/badge/-DESCENT-2196F3?style=flat-square) | V/S < -2 m/s |
| ![](https://img.shields.io/badge/-LANDING-9C27B0?style=flat-square) | Alt < 1000m + decelerating |
| ![](https://img.shields.io/badge/-LANDED-808080?style=flat-square) | Speed < 10 km/h for 2 min |

### Cockpit HUD
- Speed (km/h or knots)
- Altitude (ft)
- Vertical speed bar with color coding
- Distance traveled (km or nm)
- Heading (0-360°)
- GPS status indicator (OK / WEAK / LOST-DR / NO GPS)
- Battery level with thermal state
- Turbulence score (SMOOTH → EXTREME)
- ETA display

### Offline Map
- **Vector Radar** (default): black background, green grid, trajectory overlay, airplane icon with heading rotation, compass rose — works 100% offline
- **MapKit** (optional): satellite imagery with cached tiles

### GPS Failure Handling
- Dead-reckoning extrapolation using last known speed and heading
- Maximum 60-second extrapolation window
- Visual feedback: GPS status badge changes from green → orange → red
- Automatic recovery when GPS signal returns

### Battery Optimization
- Dynamic accuracy reduction at < 15% battery
- Thermal throttling under heavy load
- Batch storage writes (every 5 seconds)
- Configurable sensor update rates

### Data Persistence
- SwiftData with batch write pattern
- Douglas-Peucker trajectory compression
- Crash recovery for orphaned flight records
- Auto-flush on background transition
- Full flight replay with timeline scrubbing (1x–50x speed)

### Flight Simulator
- 3 built-in routes: Montreal–Quebec, Montreal–Paris, New York–London
- Great-circle interpolation (spherical slerp)
- Realistic altitude, speed, and turbulence profiles
- 10x time compression for quick testing

---

## Project Structure

```
AeroPulse/
├── App/
│   ├── AeroPulseApp.swift          # @main entry point
│   ├── ContentView.swift           # Tab orchestrator + service init
│   ├── Info.plist                  # Capabilities & permissions
│   └── AeroPulse.entitlements
├── Models/
│   ├── RawSensorSample.swift       # Sensor input struct
│   ├── DerivedMetrics.swift        # Calculated flight metrics
│   ├── FlightPhase.swift           # 8-phase enum with UI properties
│   ├── FlightDataPoint.swift       # @Model — persistent data point
│   └── FlightRecord.swift          # @Model — flight session metadata
├── Services/
│   ├── LocationService.swift       # CoreLocation GPS wrapper
│   ├── MotionService.swift         # CoreMotion accelerometer/gyro
│   ├── BatteryManager.swift        # Battery + thermal monitoring
│   ├── FlightDataPipeline.swift    # Core data processing orchestrator
│   ├── MetricsEngine.swift         # Haversine, bearing, smoothing
│   ├── FlightPhaseEngine.swift     # State machine for flight phases
│   ├── GPSFailureHandler.swift     # Dead-reckoning extrapolation
│   ├── StorageService.swift        # SwiftData persistence + compression
│   └── FlightSimulatorService.swift# Simulated flight generator
├── Views/
│   ├── CockpitView.swift           # Main HUD display
│   ├── RadarMapView.swift          # Vector radar + MapKit toggle
│   ├── FlightListView.swift        # Flight history
│   ├── FlightReplayView.swift      # Flight playback
│   ├── SettingsView.swift          # Settings + system status
│   └── Components/
│       └── GaugeView.swift         # Instrument gauges + indicators
├── Utils/
│   ├── Constants.swift             # AeroConstants enum
│   ├── ExponentialSmoother.swift   # Smoothing filter
│   └── DouglasPeucker.swift        # Trajectory compression
└── Assets.xcassets/
    ├── AppIcon.appiconset/         # 1024x1024 app icon
    └── AccentColor.colorset/       # Cyan (#00DEFF)
```

---

## Requirements

| Requirement | Value |
|---|---|
| ![](https://img.shields.io/badge/iOS-17.0%2B-000000?style=flat-square&logo=apple&logoColor=white) | Minimum deployment target |
| ![](https://img.shields.io/badge/Xcode-15%2B-147EFB?style=flat-square&logo=xcode&logoColor=white) | Build tool |
| ![](https://img.shields.io/badge/Swift-5.9-F05138?style=flat-square&logo=swift&logoColor=white) | Language version |
| ![](https://img.shields.io/badge/device-iPhone-333333?style=flat-square&logo=apple&logoColor=white) | GPS-capable device |

---

## Permissions

| Permission | Reason |
|---|---|
| `NSLocationAlwaysAndWhenInUseUsageDescription` | Continuous flight tracking in background |
| `NSLocationWhenInUseUsageDescription` | Flight position, speed, altitude |
| `NSMotionUsageDescription` | Turbulence detection via accelerometer |
| `UIBackgroundModes: location` | Background location updates |

---

## Formulas

### Haversine Distance
```
a = sin²(Δlat/2) + cos(lat₁) · cos(lat₂) · sin²(Δlon/2)
c = 2 · atan2(√a, √(1−a))
d = R · c      (R = 6,371,000 m)
```

### Bearing
```
θ = atan2(sin(Δlon)·cos(lat₂), cos(lat₁)·sin(lat₂) − sin(lat₁)·cos(lat₂)·cos(Δlon))
```

### Exponential Smoothing
```
smoothed = α · new + (1 − α) · previous
```
| Signal | α |
|---|---|
| Speed | 0.20 |
| Altitude | 0.10 |
| Vertical Speed | 0.15 |

### Turbulence Score
```
turbulence = min(1.0, variance(acceleration_buffer) × 10)
```

---

## Design Philosophy

> AeroPulse is a personal flight recorder in your pocket — not a cloud-dependent app.

- **Zero internet dependency** — every feature works in airplane mode
- **Maximum resilience** — GPS failure handling, crash recovery, battery optimization
- **Maximum precision** — Haversine math, exponential smoothing, state machine hysteresis
- **Immersive cockpit UX** — dark theme, monospace fonts, real-time instruments

---

## Author

**Simon-Pierre Boucher**

<p>
  <a href="https://github.com/simonpierreboucher02">
    <img src="https://img.shields.io/badge/GitHub-simonpierreboucher02-181717?style=for-the-badge&logo=github&logoColor=white" alt="GitHub"/>
  </a>
</p>

---

## License

```
MIT License

Copyright (c) 2026 Simon-Pierre Boucher

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
