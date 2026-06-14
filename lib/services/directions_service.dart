import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_util' as js_util;

import '../models/location.dart';

class DirectionsResponse {
  final bool success;
  final int distanceMeters;
  final int durationSeconds;
  final List<LatLng> points;
  final String apiStatus;
  final String? errorMessage;

  DirectionsResponse({
    required this.success,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.points,
    required this.apiStatus,
    this.errorMessage,
  });
}

class DirectionsService {
  static const String _apiKey = 'AIzaSyAJGUYUdhVOmp1DoDe640xRLCE7JjFZdMw';
  static const String _baseUrl =
      'https://maps.googleapis.com/maps/api/directions/json';

  final Map<String, DirectionsResponse> _cache = {};

  Future<DirectionsResponse> requestDirections(
      Location origin, Location destination) async {
    final cacheKey =
        '${origin.latitude},${origin.longitude}->${destination.latitude},${destination.longitude}';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey]!;

    final result = kIsWeb
        ? await _webRequest(origin, destination)
        : await _restRequest(origin, destination);
    _cache[cacheKey] = result;
    return result;
  }

  // ── Web: JS bridge in index.html → Promise → Dart Future ──────────────────

  Future<DirectionsResponse> _webRequest(
      Location origin, Location destination) async {
    try {
      final fn = js_util.getProperty<Object>(
          js_util.globalThis, 'routewise_getDirections');

      final promise = js_util.callMethod<Object>(fn, 'call', [
        js_util.globalThis,
        origin.latitude,
        origin.longitude,
        destination.latitude,
        destination.longitude,
      ]);

      final String jsonStr =
          await js_util.promiseToFuture<String>(promise);

      final Map<String, dynamic> data =
          jsonDecode(jsonStr) as Map<String, dynamic>;

      if (data['success'] != true) {
        return DirectionsResponse(
          success: false,
          distanceMeters: 0,
          durationSeconds: 0,
          points: [],
          apiStatus: data['status'] as String? ?? 'UNKNOWN',
          errorMessage: 'JS DirectionsService: ${data['status']}',
        );
      }

      final rawPoints = data['points'] as List<dynamic>;
      final points = rawPoints.map((p) {
        final pair = p as List<dynamic>;
        return LatLng((pair[0] as num).toDouble(), (pair[1] as num).toDouble());
      }).toList();

      print(
          '[WebDirectionsService] ${origin.name} -> ${destination.name} | points=${points.length}');
      if (points.length < 20) {
        print('[GEO-PROOF] *** Road geometry missing *** (${points.length} pts)');
      } else if (points.length > 50) {
        print('[GEO-PROOF] *** Road geometry present *** (${points.length} pts)');
      }

      return DirectionsResponse(
        success: true,
        distanceMeters: (data['distanceMeters'] as num).toInt(),
        durationSeconds: (data['durationSeconds'] as num).toInt(),
        points: points,
        apiStatus: 'OK',
      );
    } catch (e) {
      return DirectionsResponse(
        success: false,
        distanceMeters: 0,
        durationSeconds: 0,
        points: [],
        apiStatus: 'ERROR',
        errorMessage: e.toString(),
      );
    }
  }

  // ── Mobile: REST Directions API ────────────────────────────────────────────

  Future<DirectionsResponse> _restRequest(
      Location origin, Location destination) async {
    final uri = Uri.parse('$_baseUrl'
        '?origin=${origin.latitude},${origin.longitude}'
        '&destination=${destination.latitude},${destination.longitude}'
        '&key=$_apiKey&mode=driving');

    try {
      final response = await http.get(uri);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final String apiStatus = body['status'] as String? ?? 'UNKNOWN';
      final routesReturned = (body['routes'] as List).length;

      if (response.statusCode != 200 ||
          apiStatus != 'OK' ||
          routesReturned == 0) {
        return DirectionsResponse(
          success: false,
          distanceMeters: 0,
          durationSeconds: 0,
          points: [],
          apiStatus: apiStatus,
          errorMessage: body['error_message'] as String? ?? apiStatus,
        );
      }

      final route = (body['routes'] as List).first as Map<String, dynamic>;
      final legs = route['legs'] as List<dynamic>;
      int totalDistance = 0;
      int totalDuration = 0;
      final points = <LatLng>[];

      for (final leg in legs) {
        totalDistance +=
            (leg['distance'] as Map<String, dynamic>)['value'] as int;
        totalDuration +=
            (leg['duration'] as Map<String, dynamic>)['value'] as int;
        for (final step in leg['steps'] as List<dynamic>) {
          final encoded =
              (step['polyline'] as Map<String, dynamic>)['points'] as String;
          points.addAll(_decodePolyline(encoded));
        }
      }

      if (points.length <= 2 && route.containsKey('overview_polyline')) {
        final overview =
            (route['overview_polyline'] as Map<String, dynamic>)['points']
                as String;
        final overviewPts = _decodePolyline(overview);
        if (overviewPts.length > points.length) {
          points
            ..clear()
            ..addAll(overviewPts);
        }
      }

      return DirectionsResponse(
        success: true,
        distanceMeters: totalDistance,
        durationSeconds: totalDuration,
        points: points,
        apiStatus: apiStatus,
      );
    } catch (e) {
      return DirectionsResponse(
        success: false,
        distanceMeters: 0,
        durationSeconds: 0,
        points: [],
        apiStatus: 'ERROR',
        errorMessage: e.toString(),
      );
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    final points = <LatLng>[];
    int index = 0, lat = 0, lng = 0;
    while (index < encoded.length) {
      int shift = 0, result = 0, byte;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20);
      lat += ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      shift = 0;
      result = 0;
      do {
        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20);
      lng += ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }
}
