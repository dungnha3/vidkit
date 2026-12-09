import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class SuggestionService {
  final Dio _dio = Dio();

  /// Fetches search suggestions from Google's unofficial API.
  /// 
  /// The API returns a JSON array where the second element is an array of strings.
  /// Example: ["query", ["suggestion1", "suggestion2", ...]]
  Future<List<String>> getSuggestions(String query) async {
    if (query.isEmpty) {
      return [];
    }

    final url = 'https://suggestqueries.google.com/complete/search?client=firefox&q=${Uri.encodeComponent(query)}';

    try {
      final response = await _dio.get<dynamic>(url);
      if (response.statusCode == 200) {
        dynamic data;
        if (response.data is String) {
          // If server returns application/x-suggestions+json, Dio treats it as String
          data = jsonDecode(response.data as String);
        } else {
          data = response.data;
        }
        if (data is List && data.length > 1 && data[1] is List) {
          // The suggestions are in the second element of the root array.
          return List<String>.from(data[1] as Iterable<dynamic>);
        }
      }
      return [];
    } catch (e) {
      // Silently fail, as suggestions are not critical.
      debugPrint('Failed to fetch suggestions: $e');
      return [];
    }
  }
}
