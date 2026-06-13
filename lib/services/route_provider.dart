import 'package:flutter/material.dart';
import '../models/destination.dart';
import '../services/route_optimizer.dart';
import '../services/location_service.dart';

class RouteProvider extends ChangeNotifier {
  // Default home base in San Francisco
  Destination _home = const Destination(
    id: 'home_base',
    name: 'San Francisco (Home)',
    latitude: LocationService.defaultHomeLat,
    longitude: LocationService.defaultHomeLon,
    isHome: true,
  );

  List<Destination> _destinations = [];
  bool _isOptimized = false;
  bool _isDarkMode = true;

  Destination get home => _home;
  List<Destination> get destinations => _destinations;
  bool get isOptimized => _isOptimized;
  bool get isDarkMode => _isDarkMode;

  /// Returns the current active route sequence (starting with home, then stops).
  List<Destination> get activeRoute => [ ..._destinations ];

  double get totalDistance {
    return RouteOptimizer.calculateRouteDistance(_home, _destinations);
  }

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  void updateHome(Destination newHome) {
    _home = newHome;
    _isOptimized = false;
    notifyListeners();
  }

  void addDestination(Destination destination) {
    // If we already have the destination, ignore
    if (_destinations.any((d) => d.id == destination.id)) return;
    
    _destinations.add(destination);
    _isOptimized = false;
    notifyListeners();
  }

  void removeDestination(String id) {
    _destinations.removeWhere((d) => d.id == id);
    _isOptimized = false;
    notifyListeners();
  }

  void toggleVisited(String id) {
    final index = _destinations.indexWhere((d) => d.id == id);
    if (index != -1) {
      _destinations[index] = _destinations[index].copyWith(
        isVisited: !_destinations[index].isVisited,
      );
      notifyListeners();
    }
  }

  void reorderDestinations(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    final Destination item = _destinations.removeAt(oldIndex);
    _destinations.insert(newIndex, item);
    _isOptimized = false;
    notifyListeners();
  }

  void optimizeRoute() {
    if (_destinations.isEmpty) return;
    
    final optimized = RouteOptimizer.optimize(_home, _destinations);
    _destinations = optimized;
    _isOptimized = true;
    notifyListeners();
  }

  void clearRoute() {
    _destinations.clear();
    _isOptimized = false;
    notifyListeners();
  }

  /// Sets up an initial list of coordinates for a stunning demo experience.
  void loadDemoData() {
    _destinations = [
      const Destination(id: 'd1', name: 'Supermarket', latitude: 37.7699, longitude: -122.4468),
      const Destination(id: 'd2', name: 'Office', latitude: 37.7891, longitude: -122.4014),
      const Destination(id: 'd3', name: 'Central Park', latitude: 37.7694, longitude: -122.4862),
      const Destination(id: 'd4', name: 'Gym', latitude: 37.7608, longitude: -122.4350),
      const Destination(id: 'd5', name: 'Coffee Shop', latitude: 37.7599, longitude: -122.4148),
    ];
    _isOptimized = false;
    notifyListeners();
  }
}
