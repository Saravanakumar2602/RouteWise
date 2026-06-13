import 'package:flutter/material.dart';
import '../models/location.dart';
import '../services/route_optimizer.dart';

class RouteProvider extends ChangeNotifier {
  Location _home = const Location(
    id: 'home_base',
    name: 'Home Base',
    latitude: 0.0,
    longitude: 0.0,
  );

  final List<Location> _stops = [];
  bool _isOptimized = false;
  bool _isDarkMode = true;

  Location get home => _home;
  List<Location> get stops => List.unmodifiable(_stops);
  bool get isOptimized => _isOptimized;
  bool get isDarkMode => _isDarkMode;

  /// Returns the current active route stops.
  List<Location> get activeRoute => List.unmodifiable(_stops);

  double get totalDistance {
    return RouteOptimizer.calculateRouteDistance(_home, _stops);
  }

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  void updateHome(Location newHome) {
    _home = newHome;
    _isOptimized = false;
    notifyListeners();
  }

  void addStop(Location stop) {
    if (_stops.any((existing) => existing.id == stop.id)) return;
    _stops.add(stop);
    _isOptimized = false;
    notifyListeners();
  }

  void removeStop(String id) {
    _stops.removeWhere((stop) => stop.id == id);
    _isOptimized = false;
    notifyListeners();
  }

  void toggleVisited(String id) {
    final index = _stops.indexWhere((stop) => stop.id == id);
    if (index == -1) return;

    _stops[index] = _stops[index].copyWith(
      visited: !_stops[index].visited,
    );
    notifyListeners();
  }

  void reorderStops(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    final Location item = _stops.removeAt(oldIndex);
    _stops.insert(newIndex, item);
    _isOptimized = false;
    notifyListeners();
  }

  void optimizeRoute() {
    if (_stops.isEmpty) return;

    final optimized = RouteOptimizer.optimize(_home, _stops);
    _stops
      ..clear()
      ..addAll(optimized);
    _isOptimized = true;
    notifyListeners();
  }

  void clearStops() {
    _stops.clear();
    _isOptimized = false;
    notifyListeners();
  }
}
