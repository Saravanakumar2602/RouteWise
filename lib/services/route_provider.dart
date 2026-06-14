import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/local_storage_service.dart';
import '../models/location.dart';
import '../services/directions_service.dart';
import '../services/geocoding_service.dart';
import '../services/location_service.dart';
import '../services/route_optimizer.dart';

class RouteProvider extends ChangeNotifier {
  RouteProvider() {
    loadSavedHome();
  }

  Location _home = const Location(
    id: 'home_base',
    name: 'Home Base',
    latitude: 0.0,
    longitude: 0.0,
  );

  final List<Location> _stops = [];
  bool _isOptimized = false;
  bool _isDarkMode = true;
  bool _isRouting = false;
  bool _usingDirections = false;
  String _routeApiStatus = 'UNKNOWN';
  int _routePointCount = 0;
  int _routeDistanceMeters = 0;
  int _routeDurationSeconds = 0;
  String? _routeError;
  Set<Polyline> _routePolylines = {};
  List<RouteSegmentInfo> _routeSegmentInfo = [];
  final DirectionsService _directionsService = DirectionsService();
  final GeocodingService _geocodingService = GeocodingService();
  final _storage = LocalStorageServiceImpl();

  static const String _homeStorageKey = 'saved_home_location';

  Location get home => _home;
  List<Location> get stops => List.unmodifiable(_stops);
  bool get isOptimized => _isOptimized;
  bool get isDarkMode => _isDarkMode;
  bool get isRouting => _isRouting;
  bool get usingDirections => _usingDirections;
  String get routeApiStatus => _routeApiStatus;
  int get routePointCount => _routePointCount;
  String get routeSourceLabel {
    if (_routeError != null) {
      return 'Directions API Failed';
    }
    if (_usingDirections) {
      return 'Directions API Active';
    }
    if (_isRouting) {
      return 'Loading Directions API...';
    }
    return 'No active route';
  }

  double get routeDistanceKm => _routeDistanceMeters / 1000.0;
  Duration get routeDuration => Duration(seconds: _routeDurationSeconds);
  String? get routeError => _routeError;
  Set<Polyline> get routePolylines => Set.unmodifiable(_routePolylines);
  List<RouteSegmentInfo> get routeSegmentInfo => List.unmodifiable(_routeSegmentInfo);
  bool get routeGeometryWarning => _routeSegmentInfo.any((info) => info.pointCount < 10);

  /// Returns the current active route stops.
  List<Location> get activeRoute => List.unmodifiable(_stops);

  double get totalDistance {
    return RouteOptimizer.calculateRouteDistance(_home, _stops);
  }

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  Future<void> loadSavedHome() async {
    final homeJson = await _storage.getString(_homeStorageKey);
    if (homeJson == null) return;

    try {
      final map = jsonDecode(homeJson) as Map<String, dynamic>;
      _home = Location.fromMap(map);
      notifyListeners();
      _refreshDirections();
    } catch (_) {
      // Ignore invalid saved data and keep default home.
    }
  }

  Future<void> saveHome(Location home) async {
    await _storage.setString(_homeStorageKey, jsonEncode(home.toMap()));
  }

  Future<void> updateHome(Location newHome) async {
    _home = newHome;
    _isOptimized = false;
    notifyListeners();
    await saveHome(newHome);
    _refreshDirections();
  }

  Future<bool> setHomeToCurrentLocation() async {
    try {
      final position = await LocationService.getCurrentPosition();
      final homeLocation = await _geocodingService.reverseGeocode(
        position.latitude,
        position.longitude,
      );
      if (homeLocation == null) return false;

      await updateHome(homeLocation.copyWith(
        id: 'home_current',
      ));
      return true;
    } catch (e) {
      debugPrint('[RouteProvider] current location error: $e');
      return false;
    }
  }

  void addStop(Location stop) {
    if (_stops.any((existing) => existing.id == stop.id)) return;
    _stops.add(stop);
    _isOptimized = false;
    notifyListeners();
    _refreshDirections();
  }

  void removeStop(String id) {
    _stops.removeWhere((stop) => stop.id == id);
    _isOptimized = false;
    notifyListeners();
    _refreshDirections();
  }

  void toggleVisited(String id) {
    final index = _stops.indexWhere((stop) => stop.id == id);
    if (index == -1) return;

    _stops[index] = _stops[index].copyWith(
      visited: !_stops[index].visited,
    );
    notifyListeners();
    _refreshDirections();
  }

  void reorderStops(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    final Location item = _stops.removeAt(oldIndex);
    _stops.insert(newIndex, item);
    _isOptimized = false;
    notifyListeners();
    _refreshDirections();
  }

  void optimizeRoute() {
    if (_stops.isEmpty) return;

    final optimized = RouteOptimizer.optimize(_home, _stops);
    _stops
      ..clear()
      ..addAll(optimized);
    _isOptimized = true;
    notifyListeners();
    _refreshDirections();
  }

  void clearStops() {
    _stops.clear();
    _isOptimized = false;
    _routePolylines = {};
    _routeSegmentInfo = [];
    _routeDistanceMeters = 0;
    _routeDurationSeconds = 0;
    _routeError = null;
    notifyListeners();
  }

  Future<void> _refreshDirections() async {
    if (_stops.isEmpty) {
      _usingDirections = false;
      _routeApiStatus = 'UNKNOWN';
      _routePointCount = 0;
      _routePolylines = {};
      _routeSegmentInfo = [];
      _routeDistanceMeters = 0;
      _routeDurationSeconds = 0;
      _routeError = null;
      notifyListeners();
      return;
    }

    _isRouting = true;
    _usingDirections = false;
    _routeError = null;
    notifyListeners();

    try {
      final List<Location> segmentPoints = [_home, ..._stops, _home];
      final List<Polyline> newPolylines = [];
      int totalDistance = 0;
      int totalDuration = 0;

      int totalPointCount = 0;
      final List<RouteSegmentInfo> newSegmentInfo = [];
      for (var i = 0; i < segmentPoints.length - 1; i++) {
        final origin = segmentPoints[i];
        final destination = segmentPoints[i + 1];
        print('[RouteProvider] Segment $i origin=${origin.name} (${origin.latitude},${origin.longitude}) destination=${destination.name} (${destination.latitude},${destination.longitude})');
        final directions = await _directionsService.requestDirections(origin, destination);

        print('[RouteProvider] Segment $i | success=${directions.success} | apiStatus=${directions.apiStatus} | points=${directions.points.length}');

        if (!directions.success) {
          _routeError = directions.errorMessage ?? 'Failed to load route directions.';
          _routeApiStatus = directions.apiStatus;
          break;
        }

        totalDistance += directions.distanceMeters;
        totalDuration += directions.durationSeconds;
        totalPointCount += directions.points.length;

        final bool originDestOnly = directions.points.length <= 2;
        final String sourceType =
            originDestOnly ? 'origin/destination only' : 'road geometry';

        final polyline = Polyline(
          polylineId: PolylineId('segment_$i'),
          points: directions.points,
          color: Colors.blueAccent,
          width: 5,
        );

        if (polyline.points.length <= 2) {
          print('[RouteProvider] WARNING: Straight-line segment $i (${polyline.points.length} pts)');
        }

        newPolylines.add(polyline);
        newSegmentInfo.add(RouteSegmentInfo(
          segmentIndex: i,
          pointCount: polyline.points.length,
          firstPoint: directions.points.first,
          secondPoint: directions.points.length > 1 ? directions.points[1] : null,
          lastPoint: directions.points.last,
          sourceType: sourceType,
        ));
      }

      if (_routeError == null && newPolylines.isNotEmpty) {
        _usingDirections = true;
        _routePolylines = newPolylines.toSet();
        _routeSegmentInfo = newSegmentInfo;
        _routeDistanceMeters = totalDistance;
        _routeDurationSeconds = totalDuration;
        _routePointCount = totalPointCount;
        _routeApiStatus = 'OK';
        print('[RouteProvider] Route complete: ${segmentPoints.length - 1} segments, $totalPointCount total points.');
      } else {
        _usingDirections = false;
        _routePolylines = {};
        _routeSegmentInfo = [];
        _routePointCount = 0;
        if (_routeError != null) {
          print('[RouteProvider] Directions API failed: $_routeError');
        }
      }
    } catch (error) {
      _routeError = 'Unable to load directions.';
      _usingDirections = false;
      _routeApiStatus = 'ERROR';
      _routePointCount = 0;
      _routeSegmentInfo = [];
      _routePolylines = {};
      print('[RouteProvider] Exception refreshing directions: $error');
    } finally {
      _isRouting = false;
      notifyListeners();
    }
  }
}

class RouteSegmentInfo {
  final int segmentIndex;
  final int pointCount;
  final LatLng firstPoint;
  final LatLng? secondPoint;
  final LatLng lastPoint;
  final String sourceType;

  RouteSegmentInfo({
    required this.segmentIndex,
    required this.pointCount,
    required this.firstPoint,
    required this.secondPoint,
    required this.lastPoint,
    required this.sourceType,
  });
}
