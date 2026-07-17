import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/location.dart';
import '../models/place_suggestion.dart';

class PlacesService {
  static String get _apiKey =>
      dotenv.env['GOOGLE_MAPS_API_KEY'] ?? 'YOUR_API_KEY_HERE';
  static const String _autocompleteUrl = 'https://maps.googleapis.com/maps/api/place/autocomplete/json';
  static const String _detailsUrl = 'https://maps.googleapis.com/maps/api/place/details/json';

  Future<List<PlaceSuggestion>> autocomplete(String input) async {
    if (input.trim().isEmpty) {
      return [];
    }

    try {
      final uri = Uri.parse(
        '$_autocompleteUrl?input=${Uri.encodeQueryComponent(input)}&types=geocode&language=en&key=$_apiKey',
      );
      final response = await http.get(uri);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final status = body['status'] as String? ?? 'UNKNOWN';
      if (status != 'OK') {
        if (kDebugMode) {
          debugPrint('[PlacesService] autocomplete failed: $status');
        }
        return [];
      }

      final predictions = body['predictions'] as List<dynamic>;
      return predictions
          .map((prediction) => PlaceSuggestion(
                placeId: prediction['place_id'] as String,
                description: prediction['description'] as String,
              ))
          .toList();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[PlacesService] autocomplete error: $error');
      }
      return [];
    }
  }

  // Backwards-compatible alias used by older call sites.
  Future<List<PlaceSuggestion>> fetchSuggestions(String input) async {
    return autocomplete(input);
  }

  Future<Location?> getPlaceDetails(String placeId) async {
    try {
      final uri = Uri.parse(
        '$_detailsUrl?place_id=${Uri.encodeQueryComponent(placeId)}&fields=name,formatted_address,geometry&key=$_apiKey',
      );
      final response = await http.get(uri);
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final status = body['status'] as String? ?? 'UNKNOWN';
      if (status != 'OK') {
        if (kDebugMode) {
          debugPrint('[PlacesService] place details failed: $status');
        }
        return null;
      }

      final result = body['result'] as Map<String, dynamic>;
      final geometry = result['geometry'] as Map<String, dynamic>;
      final location = geometry['location'] as Map<String, dynamic>;
      final name = result['formatted_address'] as String? ?? result['name'] as String? ?? 'Unknown place';

      return Location(
        id: placeId,
        placeId: placeId,
        name: name,
        latitude: (location['lat'] as num).toDouble(),
        longitude: (location['lng'] as num).toDouble(),
      );
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[PlacesService] place details error: $error');
      }
      return null;
    }
  }
}