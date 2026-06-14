import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/location.dart';
import '../models/place_suggestion.dart';

class LocationSearchService {
  static const String _apiKey = 'AIzaSyAJGUYUdhVOmp1DoDe640xRLCE7JjFZdMw';
  static const String _autocompleteUrl = 'https://maps.googleapis.com/maps/api/place/autocomplete/json';
  static const String _detailsUrl = 'https://maps.googleapis.com/maps/api/place/details/json';

  Future<List<PlaceSuggestion>> fetchSuggestions(String input) async {
    if (input.trim().isEmpty) return [];

    final uri = Uri.parse(
      '$_autocompleteUrl?input=${Uri.encodeQueryComponent(input)}&types=geocode&language=en&key=$_apiKey',
    );

    final response = await http.get(uri);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final status = body['status'] as String? ?? 'UNKNOWN';
    if (status != 'OK') {
      debugPrint('[LocationSearchService] autocomplete failed: $status');
      return [];
    }

    final predictions = body['predictions'] as List<dynamic>;
    return predictions.map((prediction) {
      return PlaceSuggestion(
        placeId: prediction['place_id'] as String,
        description: prediction['description'] as String,
      );
    }).toList();
  }

  Future<Location?> getPlaceDetails(String placeId) async {
    final uri = Uri.parse(
      '$_detailsUrl?place_id=${Uri.encodeQueryComponent(placeId)}&fields=name,formatted_address,geometry&key=$_apiKey',
    );

    final response = await http.get(uri);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final status = body['status'] as String? ?? 'UNKNOWN';
    if (status != 'OK') {
      debugPrint('[LocationSearchService] place details failed: $status');
      return null;
    }

    final result = body['result'] as Map<String, dynamic>;
    final geometry = result['geometry'] as Map<String, dynamic>;
    final location = geometry['location'] as Map<String, dynamic>;
    final name = result['name'] as String? ?? result['formatted_address'] as String? ?? 'Unknown place';
    final formattedAddress = result['formatted_address'] as String? ?? name;

    return Location(
      id: placeId,
      placeId: placeId,
      name: formattedAddress,
      latitude: (location['lat'] as num).toDouble(),
      longitude: (location['lng'] as num).toDouble(),
    );
  }
}
