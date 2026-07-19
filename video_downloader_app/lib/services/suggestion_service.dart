import 'dart:convert';
import 'package:dio/dio.dart';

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

    // This is an unofficial, public API used by browsers like Firefox.
    final url = 'http://suggestqueries.google.com/complete/search?client=firefox&q=';

    try {
      final response = await _dio.get(url);
      if (response.statusCode == 200 && response.data is List) {
        final data = response.data as List;
        if (data.length > 1 && data[1] is List) {
          // The suggestions are in the second element of the root array.
          return List<String>.from(data[1]);
        }
      }
      return [];
    } catch (e) {
      // Silently fail, as suggestions are not critical.
      print('Failed to fetch suggestions: ');
      return [];
    }
  }
}