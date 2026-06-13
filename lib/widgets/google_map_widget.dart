import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../services/map_service.dart';
import '../services/route_provider.dart';
import '../models/location.dart';

class GoogleMapWidget extends StatefulWidget {
  const GoogleMapWidget({super.key});

  @override
  State<GoogleMapWidget> createState() => _GoogleMapWidgetState();
}

class _GoogleMapWidgetState extends State<GoogleMapWidget> {
  GoogleMapController? _controller;
  final Completer<GoogleMapController> _controllerCompleter = Completer();

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _moveCameraToBounds(LatLngBounds bounds) async {
    if (_controller == null) return;
    try {
      await _controller!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
    } catch (_) {
      // On web the camera update may fail if map not rendered yet; try a basic move.
      final center = LatLng(
        (bounds.northeast.latitude + bounds.southwest.latitude) / 2,
        (bounds.northeast.longitude + bounds.southwest.longitude) / 2,
      );
      await _controller!.animateCamera(CameraUpdate.newLatLngZoom(center, 12));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RouteProvider>(
      builder: (context, provider, child) {
        final Location home = provider.home;
        final List<Location> stops = provider.stops;

        final markers = MapService.buildMarkers(home, stops);
        final polylines = MapService.buildRoutePolylines(home, provider.stops);
        final bounds = MapService.computeBounds(home, stops);

        // When controller is ready, animate to bounds.
        if (_controllerCompleter.isCompleted && _controller != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _moveCameraToBounds(bounds));
        }

        return GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng(home.latitude, home.longitude),
            zoom: 10,
          ),
          onMapCreated: (controller) {
            if (!_controllerCompleter.isCompleted) {
              _controllerCompleter.complete(controller);
            }
            _controller = controller;
            WidgetsBinding.instance.addPostFrameCallback((_) => _moveCameraToBounds(bounds));
          },
          myLocationEnabled: false,
          markers: markers,
          polylines: polylines,
          mapType: MapType.normal,
          zoomControlsEnabled: false,
          compassEnabled: true,
        );
      },
    );
  }
}
