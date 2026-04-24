# CLAUDE.md — AeroPulse OFFLINE-FIRST (ULTRA DETAILED ENGINE SPEC)

## OBJECTIF

Construire une app iOS 100% fonctionnelle sans Wi-Fi ni réseau cellulaire, capable de tracker un vol complet avec une précision maximale possible à partir du matériel iPhone.

L'app doit être conçue comme un système embarqué autonome (type avionique simplifiée), pas comme une app dépendante d'API.

---

# 1. ARCHITECTURE GLOBALE (OFFLINE CORE)

## Principe clé

Tout repose sur un pipeline local :

```
SENSORS → RAW DATA → FILTER → METRICS ENGINE → STORAGE → UI
```

Aucun point du pipeline ne dépend d'internet.

---

# 2. CAPTEURS UTILISÉS (HARDWARE LAYER)

## 2.1 CoreLocation

```swift
CLLocationManager
```

Données utilisées :

- latitude (Double)
- longitude (Double)
- altitude (Double, meters)
- speed (m/s)
- course (degrees)
- horizontalAccuracy (meters)
- verticalAccuracy (meters)
- timestamp

Fréquence attendue :
- ~1 Hz à ~5 Hz (variable)

---

## 2.2 CoreMotion

```swift
CMMotionManager
```

Données utilisées :

- userAcceleration (x, y, z)
- gravity (x, y, z)
- attitude (pitch, roll, yaw)
- rotationRate

Utilisation :

- détecter turbulence (variance accélération)
- stabiliser vitesse/altitude
- détecter phases dynamiques (takeoff)

---

## 2.3 UIDevice / ProcessInfo

- battery level
- thermal state
- uptime

---

# 3. PIPELINE DE DONNÉES (CRITIQUE)

Créer un moteur central :

```swift
final class FlightDataPipeline
```

## Étapes

### 1. Raw Input

Entrée :

```swift
struct RawSensorSample {
    let location: CLLocation
    let motion: CMDeviceMotion?
    let timestamp: Date
}
```

---

### 2. Validation

Filtrer :

- accuracy > 200m → rejet
- altitude aberrante → clamp
- speed < 0 → reset
- timestamps non monotones → corriger

---

### 3. Smoothing (IMPORTANT)

Implémenter :

- moving average
- exponential smoothing

Exemple :

```swift
smoothedSpeed = alpha * newSpeed + (1 - alpha) * previousSpeed
```

alpha recommandé :
- speed: 0.2
- altitude: 0.1

---

### 4. Derived Metrics

Créer :

```swift
struct DerivedMetrics {
    let groundSpeed
    let verticalSpeed
    let heading
    let distanceDelta
    let totalDistance
    let accelerationMagnitude
}
```

---

### 5. State Machine

Déterminer :

- phase de vol
- stabilité
- anomalies

---

### 6. Storage

Persist chaque point :

- batch write (toutes les 5–10 secondes)
- éviter write constant (battery)

---

# 4. CALCULS (FORMULES EXACTES)

## 4.1 Distance (Haversine)

```swift
func haversine(lat1, lon1, lat2, lon2) -> meters
```

Utiliser rayon Terre = 6371000m

---

## 4.2 Vitesse sol

Si GPS speed invalide :

```swift
speed = distance / deltaTime
```

---

## 4.3 Vitesse verticale

```swift
verticalSpeed = (alt2 - alt1) / deltaTime
```

Unité :
- m/s
- convertir en ft/min

---

## 4.4 Heading

```swift
atan2(y, x)
```

Convertir en degrés 0–360

---

## 4.5 ETA

```swift
eta = remainingDistance / currentSpeed
```

Ajouter fallback si speed instable.

---

## 4.6 Turbulence Score (PROXY)

```swift
turbulence = variance(acceleration over window)
```

Fenêtre :
- 5 à 10 secondes

---

# 5. STATE MACHINE (FLIGHT PHASE ENGINE)

Créer :

```swift
final class FlightPhaseEngine
```

## Inputs :

- speed
- altitude
- verticalSpeed

## Règles précises

### Taxi

- speed < 40 km/h
- altitude ~ sol

---

### Takeoff

- speed augmente rapidement (> 100 km/h)
- verticalSpeed > 2 m/s

---

### Climb

- verticalSpeed > 3 m/s
- altitude en hausse constante

---

### Cruise

- verticalSpeed ≈ 0
- speed stable
- altitude stable (> 8000m)

---

### Descent

- verticalSpeed < -2 m/s

---

### Landing

- altitude < 1000m
- speed décroît

---

### Landed

- speed < 10 km/h pendant 2 min

---

# 6. GPS FAILURE HANDLING (CRITICAL)

Créer fallback :

## Si perte GPS :

- extrapoler position :

```swift
newLat = lastLat + speed * cos(heading) * dt
newLon = lastLon + speed * sin(heading) * dt
```

- limiter durée extrapolation (max 60 sec)

---

# 7. STOCKAGE (LOCAL-FIRST)

## Choix

SwiftData recommandé

---

## Optimisation

- stocker point toutes les 2–5 secondes
- compresser trajectoire avec Douglas-Peucker
- garder full data brut + version compressée

---

## Sécurité

- stockage chiffré (FileProtectionComplete)

---

# 8. MAP ENGINE (OFFLINE STRATEGY)

## Mode fallback (OBLIGATOIRE)

Si pas de carte :

- afficher :
  - fond noir
  - grille
  - trajectoire vectorielle
  - avion

---

## Mode cache

Avant vol :

- précharger zone (MapKit snapshot)

---

## Mode avancé

- support MBTiles
- loader local tiles

---

# 9. UI COCKPIT (REAL-TIME)

Créer un HUD :

## Layout

Top:
- phase
- temps
- ETA

Center:
- radar / map

Bottom:
- speed
- altitude
- vertical speed
- distance

---

## Rafraîchissement

- UI: 60 FPS
- données: 1–5 Hz

---

# 10. BATTERY MANAGEMENT (CRITICAL)

## Réglages

```swift
desiredAccuracy = kCLLocationAccuracyBest
distanceFilter = kCLDistanceFilterNone
activityType = .airborne
```

---

## Optimisation dynamique

Si stable :

- réduire updates

Si phase active :

- full precision

---

# 11. BACKGROUND EXECUTION

Activer :

- location updates background
- processing mode

---

## Gestion lifecycle

- sauvegarde automatique toutes les 10 sec
- resume session si crash

---

# 12. SIMULATEUR (OBLIGATOIRE)

Créer :

```swift
FlightSimulatorService
```

Simuler :

- route réaliste (great circle)
- vitesse variable
- turbulence

---

# 13. TESTING SCENARIOS

## Tests obligatoires

1. Mode avion complet
2. 10h simulation
3. perte GPS
4. batterie faible
5. app kill + restart

---

# 14. PERFORMANCE TARGET

- CPU < 15%
- Battery drain < 10% / heure
- mémoire < 150 MB
- aucune fuite mémoire

---

# 15. DESIGN PHILOSOPHY

AeroPulse doit fonctionner comme :

> une boîte noire de vol personnelle dans ta poche

- aucune dépendance cloud
- résilience maximale
- précision maximale possible
- UX cockpit immersive

---

# 16. RÈGLE ABSOLUE

Si une feature dépend d'internet :

- elle doit être optionnelle
- jamais critique

---

# 17. PRIORITÉ DE BUILD

1. LocationService
2. Pipeline
3. MetricsEngine
4. StateMachine
5. Storage
6. UI cockpit
7. Map fallback
8. Replay

---

# 18. DEFINITION DE SUCCÈS

L'app est valide si :

- fonctionne 100% en mode avion
- track un vol complet
- produit un replay cohérent
- aucune donnée perdue
- UX fluide
