# RouteWise - Route Optimization Flutter App

A premium, modern route optimization and planning application built using **Flutter and Dart**. RouteWise helps users visit multiple locations in the most mathematically efficient order and return home safely.

It implements a modern **Material 3 Design System** with dynamic dark mode styling, a custom vector topology route visualizer, and a Traveling Salesperson Problem (TSP) solver.

---

## 🏗️ Project Architecture (Clean Architecture)

The project structure is organized cleanly to separate data, logic, and presentation concerns:

```
e:\Saravana\RouteWise\
├── pubspec.yaml                 # Packages, assets, and project dependencies
├── analysis_options.yaml        # Static analyzer & linter configurations
├── README.md                    # Setup, running, and maps API integration guide
└── lib\
    ├── main.dart                # Application bootstrap and ChangeNotifier setup
    ├── models\
    │   └── destination.dart     # Destination data class (Entity)
    ├── services\
    │   ├── route_provider.dart  # Application State Manager (ChangeNotifier)
    │   ├── route_optimizer.dart # Mathematical TSP solver (Nearest Neighbor & Brute Force)
    │   └── location_service.dart# Location service stubs & geocoder fallback
    ├── screens\
    │   └── home_screen.dart     # Main dashboard interface
    ├── widgets\
    │   ├── destination_card.dart# Customizable route node card
    │   ├── route_timeline.dart  # Vertical timeline step overview
    │   ├── route_map_painter.dart# Custom Painter vector topology visualizer
    │   └── add_destination_dialog.dart # Premium input form for adding stops
    └── utils\
        ├── constants.dart       # Styles, colors, gradients, spacing tokens
        └── theme.dart           # Custom Light/Dark Material 3 theme configurations
```

---

## ⚡ Key Features

1. **Intelligent Route Optimization (TSP)**:
   - For **8 or fewer stops**, runs an exact **Brute Force Solver** with path pruning to guarantee the global optimum (absolute shortest travel distance).
   - For **9+ stops**, falls back to a fast **Nearest Neighbor Heuristic** solver ($O(N^2)$) to keep the app responsive.
2. **Interactive Route Topology Visualizer**:
   - projects relative lat/long coordinates onto a scaled grid.
   - Displays markers for Home Base, Pending Stops, and Visited Stops.
   - Draws path lines with motion indicator arrows and a dashed line mapping the final return leg back to home base.
3. **Flexible Sequencing**:
   - Drag and drop stops in the **Stops** tab to adjust orders manually, or click **Optimize** to let the math engine compute the best flow.
4. **Dynamic Dark/Light Mode**:
   - Built-in toggles styling high-fidelity backgrounds, elevations, and text readability parameters.

---

## 🚀 Setup & Execution Guide

Follow these steps to run the application on your computer:

### Step 1: Install the Flutter SDK
If you do not have Flutter installed on your computer:
1. Download the Flutter SDK from the [Official Flutter Website](https://docs.flutter.dev/get-started/install/windows).
2. Extract the file to a local path (e.g. `C:\src\flutter`).
3. Add the `flutter/bin` folder to your system **Path** Environment Variable.
4. Run terminal check:
   ```bash
   flutter doctor
   ```

### Step 2: Initialize Platform Packages
Since we created only the source files under `lib/`, you must generate the runner platforms (Android, iOS, Web, Windows) by running the following command in the project root:
```powershell
cd e:\Saravana\RouteWise
flutter create .
```
*Note: This command will not overwrite your `lib/` directory or `pubspec.yaml`, it will only add the native wrapper files.*

### Step 3: Fetch Dependencies
Verify packages are retrieved:
```bash
flutter pub get
```

### Step 4: Run the App
Launch the app on web browser (Chrome) or connected device:
```bash
flutter run
```

---

## 🗺️ Future Google Maps & Geolocator Configuration

To transition from our interactive vector map visualizer to native Google Maps, follow these guidelines:

### 1. Enable Packages in `pubspec.yaml`
We have already pre-configured `google_maps_flutter` and `geolocator` in your dependencies:
```yaml
dependencies:
  google_maps_flutter: ^2.6.2
  geolocator: ^11.0.0
```

### 2. Configure Android API Key
Open `android/app/src/main/AndroidManifest.xml` (created in Step 2) and insert your Google Maps API Key within the `<application>` tag:
```xml
<meta-data android:name="com.google.android.geo.API_KEY"
           android:value="YOUR_ANDROID_API_KEY_HERE"/>
```

Also, add location permissions inside `<manifest>`:
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

### 3. Configure iOS API Key
Open `ios/Runner/AppDelegate.swift` and configure the GMSServices API Key before launching:
```swift
import UIKit
import Flutter
import GoogleMaps // Add this

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("YOUR_IOS_API_KEY_HERE") // Add this line
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

Also, open `ios/Runner/Info.plist` and add permission descriptions:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>RouteWise needs location access to pinpoint your starting home base.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>RouteWise needs background location access to compute routes.</string>
```

### 4. Swap Widget for Map rendering
Inside `lib/screens/home_screen.dart`, replace the `CustomPaint` widget with the `GoogleMap` widget:
```dart
GoogleMap(
  initialCameraPosition: CameraPosition(
    target: LatLng(home.latitude, home.longitude),
    zoom: 12,
  ),
  markers: _buildGoogleMapsMarkers(home, activeRoute),
  polylines: _buildGoogleMapsPolylines(home, activeRoute),
)
```
