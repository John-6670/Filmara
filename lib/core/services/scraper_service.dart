import 'package:dio/dio.dart';

class ScraperService {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
      },
    ),
  );

  Future<String> fetchHtml(String url) async {
    final response = await _dio.get(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to load page');
    }

    return response.data.toString();
  }
}