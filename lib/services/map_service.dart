import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/location.dart';
import 'package:flutter/material.dart';

class MapService {
  /// Build markers for home and stops with distinct colors for home/pending/visited.
  static Set<Marker> buildMarkers(Location home, List<Location> stops) {
    final Set<Marker> markers = {};

    markers.add(Marker(
      markerId: const MarkerId('home'),
      position: LatLng(home.latitude, home.longitude),
      infoWindow: InfoWindow(title: home.name, snippet: 'Home'),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
    ));

    for (final stop in stops) {
      final hue = stop.visited ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueOrange;
      markers.add(Marker(
        markerId: MarkerId(stop.id),
        position: LatLng(stop.latitude, stop.longitude),
        infoWindow: InfoWindow(title: stop.name),
        icon: BitmapDescriptor.defaultMarkerWithHue(hue),
      ));
    }

    return markers;
  }

  /// Build a single polyline that connects home -> stops (in order) -> home.
  static Set<Polyline> buildRoutePolylines(Location home, List<Location> optimizedStops) {
    final List<LatLng> points = [];
    points.add(LatLng(home.latitude, home.longitude));
    for (final s in optimizedStops) {
      points.add(LatLng(s.latitude, s.longitude));
    }
    points.add(LatLng(home.latitude, home.longitude));

    final polyline = Polyline(
      polylineId: const PolylineId('route'),
      points: points,
      color: Colors.blueAccent,
      width: 4,
    );

    return {polyline};
  }

  /// Compute LatLngBounds that include all provided locations; if only one point
  /// is available, returns a tiny bounds around that point so camera update works.
  static LatLngBounds computeBounds(Location home, List<Location> stops) {
    final List<LatLng> pts = [];
    pts.add(LatLng(home.latitude, home.longitude));
    for (final s in stops) {
      pts.add(LatLng(s.latitude, s.longitude));
    }

    if (pts.isEmpty) {
      return LatLngBounds(
        southwest: const LatLng(-85.0, -180.0),
        northeast: const LatLng(85.0, 180.0),
      );
    }

    double south = pts.first.latitude;
    double north = pts.first.latitude;
    double west = pts.first.longitude;
    double east = pts.first.longitude;

    for (final p in pts) {
      if (p.latitude < south) south = p.latitude;
      if (p.latitude > north) north = p.latitude;
      if (p.longitude < west) west = p.longitude;
      if (p.longitude > east) east = p.longitude;
    }

    // If bounds are degenerate (single point), expand slightly.
    if ((north - south).abs() < 1e-6) {
      north += 0.001;
      south -= 0.001;
    }
    if ((east - west).abs() < 1e-6) {
      east += 0.001;
      west -= 0.001;
    }

    return LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );
  }

  /// Prepare future hook for Directions API: placeholder that returns ordered coordinates
  /// for an external directions call. Currently returns home -> optimizedStops -> home.
  static List<LatLng> polylinePointsForDirections(Location home, List<Location> optimizedStops) {
    final List<LatLng> pts = [];
    pts.add(LatLng(home.latitude, home.longitude));
    for (final s in optimizedStops) {
      pts.add(LatLng(s.latitude, s.longitude));
    }
    pts.add(LatLng(home.latitude, home.longitude));
    return pts;
  }
}
