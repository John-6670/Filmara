import 'package:dio/dio.dart';

import '../constants/app_constants.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.baseApiUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  Future<List<int>?> getSeriesInfo(String title) async {
    try {
      final searchResponse = await _dio.get(
        '/api/search',
        queryParameters: {
          'q': title,
          'page': 1,
        },
      );

      final shows = searchResponse.data['tv_shows'] as List<dynamic>;

      if (shows.isEmpty) {
        return null;
      }

      // Find exact title match
      Map<String, dynamic>? exactMatch;

      for (final show in shows) {
        final name = (show['name'] as String).trim().toLowerCase();

        if (name == title.trim().toLowerCase()) {
          exactMatch = show as Map<String, dynamic>;
          break;
        }
      }

      if (exactMatch == null) {
        return null;
      }

      final permalink = exactMatch['permalink'];

      // Fetch show details
      final detailResponse = await _dio.get(
        '/api/show-details',
        queryParameters: {
          'q': permalink,
        },
      );

      final tvShow = detailResponse.data['tvShow'];
      final episodes = tvShow['episodes'] as List<dynamic>;

      // Unique seasons
      final seasons = episodes
          .map((e) => e['season'] as int)
          .toSet()
          .length;

      return [seasons, episodes.length];
    } catch (e) {
      return null;
    }
  }
}