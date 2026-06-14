import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_util' as js_util;

import '../models/location.dart';
import '../models/place_suggestion.dart';

class LocationSearchService {
  static const String _apiKey = 'AIzaSyAJGUYUdhVOmp1DoDe640xRLCE7JjFZdMw';
  static const String _autocompleteUrl =
      'https://maps.googleapis.com/maps/api/place/autocomplete/json';
  static const String _detailsUrl =
      'https://maps.googleapis.com/maps/api/place/details/json';

  Future<List<PlaceSuggestion>> fetchSuggestions(String input) async {
    if (input.trim().isEmpty) return [];
    return kIsWeb
        ? await _webAutoComplete(input)
        : await _restAutoComplete(input);
  }

  Future<Location?> getPlaceDetails(String placeId) async {
    return kIsWeb
        ? await _webPlaceDetails(placeId)
        : await _restPlaceDetails(placeId);
  }

  // ── Web: JS bridge ──────────────────────────────────────────────────────────

  Future<List<PlaceSuggestion>> _webAutoComplete(String input) async {
    try {
      final fn = js_util.getProperty<Object>(
          js_util.globalThis, 'routewise_autocomplete');
      final promise = js_util.callMethod<Object>(
          fn, 'call', [js_util.globalThis, input]);
      final String jsonStr = await js_util.promiseToFuture<String>(promise);
      final List<dynamic> data = jsonDecode(jsonStr) as List<dynamic>;
      return data.map((e) {
        final m = e as Map<String, dynamic>;
        return PlaceSuggestion(
          placeId: m['placeId'] as String,
          description: m['description'] as String,
        );
      }).toList();
    } catch (e) {
      debugPrint('[LocationSearchService] web autocomplete error: $e');
      return [];
    }
  }

  Future<Location?> _webPlaceDetails(String placeId) async {
    try {
      final fn = js_util.getProperty<Object>(
          js_util.globalThis, 'routewise_placeDetails');
      final promise = js_util.callMethod<Object>(
          fn, 'call', [js_util.globalThis, placeId]);
      final String jsonStr = await js_util.promiseToFuture<String>(promise);
      if (jsonStr == 'null') return null;
      final Map<String, dynamic> data =
          jsonDecode(jsonStr) as Map<String, dynamic>;
      return Location(
        id: placeId,
        placeId: placeId,
        name: data['name'] as String,
        latitude: (data['lat'] as num).toDouble(),
        longitude: (data['lng'] as num).toDouble(),
      );
    } catch (e) {
      debugPrint('[LocationSearchService] web place details error: $e');
      return null;
    }
  }

  // ── Mobile: REST ────────────────────────────────────────────────────────────

  Future<List<PlaceSuggestion>> _restAutoComplete(String input) async {
    try {
      final uri = Uri.parse(
          '$_autocompleteUrl?input=${Uri.encodeQueryComponent(input)}&types=geocode&language=en&key=$_apiKey');
      final response = await http.get(uri);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final status = body['status'] as String? ?? 'UNKNOWN';
      if (status != 'OK') {
        debugPrint('[LocationSearchService] autocomplete failed: $status');
        return [];
      }
      final predictions = body['predictions'] as List<dynamic>;
      return predictions.map((p) {
        return PlaceSuggestion(
          placeId: p['place_id'] as String,
          description: p['description'] as String,
        );
      }).toList();
    } catch (e) {
      debugPrint('[LocationSearchService] REST autocomplete error: $e');
      return [];
    }
  }

  Future<Location?> _restPlaceDetails(String placeId) async {
    try {
      final uri = Uri.parse(
          '$_detailsUrl?place_id=${Uri.encodeQueryComponent(placeId)}&fields=name,formatted_address,geometry&key=$_apiKey');
      final response = await http.get(uri);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final status = body['status'] as String? ?? 'UNKNOWN';
      if (status != 'OK') {
        debugPrint('[LocationSearchService] place details failed: $status');
        return null;
      }
      final result = body['result'] as Map<String, dynamic>;
      final geometry = result['geometry'] as Map<String, dynamic>;
      final loc = geometry['location'] as Map<String, dynamic>;
      final name = result['formatted_address'] as String? ??
          result['name'] as String? ??
          'Unknown place';
      return Location(
        id: placeId,
        placeId: placeId,
        name: name,
        latitude: (loc['lat'] as num).toDouble(),
        longitude: (loc['lng'] as num).toDouble(),
      );
    } catch (e) {
      debugPrint('[LocationSearchService] REST place details error: $e');
      return null;
    }
  }
}
