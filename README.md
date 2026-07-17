# RouteWise - Route Optimization Flutter App

A premium, modern route optimization and planning application built using **Flutter and Dart**. RouteWise helps users visit multiple locations in the most mathematically efficient order and return home safely.

It implements a modern **Material 3 Design System** with dynamic dark mode styling, a native **Google Maps** integration for interactive routing, and a **Traveling Salesperson Problem (TSP)** solver.

---

##  Project Architecture (Clean Architecture)

The project structure is organized cleanly to separate models, user interface presentation layers, and services:

```
RouteWise/
├── pubspec.yaml                 # Packages, assets, and project dependencies
├── analysis_options.yaml        # Static analyzer & linter configurations
├── README.md                    # Setup, running, and API configuration guide
└── lib/
    ├── main.dart                # Application bootstrap, initialization, and Provider setup
    ├── models/
    │   ├── location.dart        # Location data class representing home base & route stops
    │   ├── place_suggestion.dart# Suggestion entity for address autocomplete search
    │   ├── route_snapshot.dart  # Data class representing the state of the active route
    │   ├── journey_state.dart   # Model representing active journey stops and progress tracking
    │   └── journey_settings.dart # Model representing user-configurable radius, accuracy, and wake settings
    ├── screens/
    │   └── home_screen.dart     # Central dashboard layout containing the multi-tab interface
    ├── services/
    │   ├── directions_service.dart # Feeds road coordinates, distance & duration from Google Directions API
    │   ├── geocoding_service.dart  # Translates coordinate points to user-friendly addresses
    │   ├── js_util.dart            # JavaScript interop helper utilities for web platform
    │   ├── js_util_stub.dart       # VM stub fallback for JS-interop
    │   ├── location_tracker_service.dart # Subscribes to Geolocator position streams with accuracy configs
    │   ├── arrival_service.dart    # Evaluates live locations against stop arrival radii
    │   ├── voice_guidance_service.dart # TTS speech synthesizer mapping stop names
    │   ├── local_storage_service.dart # Local storage boundary interface
    │   ├── local_storage_service_stub.dart # Platform stub for local persistence fallback
    │   ├── local_storage_service_web.dart  # Web local storage implementation layer
    │   ├── location_search_service.dart    # Search service hooks for location lookup
    │   ├── location_service.dart   # GPS coordinates retrieval and geocoding fallback
    │   ├── map_service.dart        # Computes Google Map marker sets and fit bounds
    │   ├── maps_service.dart       # Platform-agnostic map settings wrapper
    │   ├── places_service.dart     # Auto-suggests location queries via Google Places API
    │   ├── route_optimizer.dart    # Math solver for TSP (Nearest Neighbor heuristic)
    │   ├── route_provider.dart     # Central state coordinator and notifier
    │   ├── storage_service.dart    # Configures Hive key-value cache box
    │   └── supabase_service.dart   # Remote user login sessions and route tables synchronizations
    ├── utils/
    │   ├── constants.dart       # Theme metrics, custom gradients, colors, padding constants
    │   └── theme.dart           # Light/Dark scheme configurations
    └── widgets/
        ├── add_location_dialog.dart # Address search form dialog with Places autocomplete
        ├── google_map_widget.dart   # Native Google Maps view drawing route legs and markers
        ├── location_card.dart       # Reorderable widget to check off/delete route stops
        ├── route_map_painter.dart   # Custom Painter topological visualizer canvas
        ├── route_timeline.dart      # Vertically ordered route timeline stepper
        ├── journey_progress_card.dart # Dashboard metrics header card
        ├── journey_status_card.dart   # Floating live position status overlay card
        ├── journey_settings_sheet.dart # Modal sheet configuring radius, voice, and wake locks
        └── arrival_bottom_sheet.dart  # Confirmation bottom sheet displaying reached stops
```

---

##  Key Features

1. **Intelligent Route Optimization (TSP)**:
   - Evaluates coordinate structures to determine the shortest round-trip path.
   - Utilizes a fast **Nearest Neighbor Heuristic** algorithm ($O(N^2)$) to compute high-efficiency route sequences instantly, keeping the UI highly responsive.
2. **Google Maps Interactive Routing**:
   - Renders routes directly onto a native Google Map container.
   - Marks positions clearly: **Home Base** (red/house icon), **Active Destination** (orange marker), **Pending Stops** (blue markers), **Visited Stops** (greyed-out indicators), and **Your Live Position** (violet marker).
   - Generates route path polyline lines highlighting direction flow.
3. **Flexible Sequencing**:
   - Supports manual drag-and-drop sequencing in the **Stops** panel via `ReorderableListView` or automated mathematical path recalculation via the **Optimize** engine.
4. **Local Database Caching (Hive)**:
   - Integrates Hive storage caching for offline data persistence.
   - Saves settings, home location coordinates, designated destination lists, and routing metrics automatically.
5. **Supabase Cloud Sync & Authentication Ready**:
   - Native integration with Supabase authentication (Sign Up, Sign In, Sign Out, session management).
   - Pre-configured schemas for pushing/pulling optimized paths directly from remote DB tables (`routes` and `stops`).
6. **Start Journey & One-Click Navigation**:
   - Real-time journey tracking dashboard panel showing progress percentages, stops traveled, and elapsed timers.
   - Redirects to native system navigation apps (native Google Maps directions) or browser fallbacks instantly.
   - Supports **Visited** (marking complete) and **Skip** (moving the stop to the end and recalculating optimized unvisited sequences starting from user's current GPS position) options.
7. **Automatic Arrival Detection & Voice Alerts**:
   - Live location tracking via Geolocator.
   - Smart arrival detection bottom sheets showing reached targets when user enters a custom radius (default 50 meters).
   - Vocal TTS announcements stating: *"You have arrived at <Stop Name>"*.
8. **Journey Settings Dashboard**:
   - Interactive M3 settings bottom sheet to configure: arrival radius bounds, Geolocator accuracy levels, voice guidance toggles, auto-centering maps, and display wake locks (`wakelock_plus`).
9. **Dynamic Theme Controller**:
   - Modern Material 3 look-and-feel with a dark mode toggler that updates backgrounds, text colors, and shadows globally.

---

##  Setup & Execution Guide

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

### Step 2: Fetch Dependencies
Verify packages are retrieved:
```bash
flutter pub get
```

### Step 3: Run the App
Launch the app on web browser (Chrome) or connected device:
```bash
flutter run
```

---

## Google Maps, Directions, & Places Configuration

To activate maps rendering and location autocompletes, configure the Google Maps API Keys:

### 1. Client-Side API Key Setup
The application loads the API key from a `.env` file at the root of the project directory.

Create a file named `.env` in the root of the project:
```env
GOOGLE_MAPS_API_KEY=YOUR_GOOGLE_MAPS_API_KEY_HERE
```
And replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with your valid Google Maps Platform API Key (with Directions API, Geocoding API, and Places API enabled).

*Note: The `.env` file is registered as an asset in `pubspec.yaml` and is listed in `.gitignore` to keep your credentials secure from version control.*

### 2. Configure Android API Key
Open [AndroidManifest.xml](file:///c:/Saravanakumar G/Projects/RouteWise/android/app/src/main/AndroidManifest.xml) and insert your Google Maps API Key within the `<application>` tag:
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
Open your native iOS runner files and set up permissions.
Open [Info.plist](file:///c:/Saravanakumar G/Projects/RouteWise/ios/Runner/Info.plist) and add permission descriptions:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>RouteWise needs location access to pinpoint your starting home base.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>RouteWise needs background location access to compute routes.</string>
```

Also, in your `AppDelegate` file, initialize the API key before launching:
```swift
import UIKit
import Flutter
import GoogleMaps

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("YOUR_IOS_API_KEY_HERE")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```
