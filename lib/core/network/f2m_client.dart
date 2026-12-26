import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';
import '../exceptions/app_exception.dart';

class F2mClient {
  late final Dio _dio;

  F2mClient({Dio? dio}) {
    _dio = dio ??
        Dio(
          BaseOptions(
            baseUrl: AppConstants.baseurl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            headers: {
              if (!kIsWeb)
                'User-Agent':
                    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
            },
          ),
        );
  }

  Future<String> getText(String pathOrUrl) {
    return _guard(() async {
      final response = await _dio.get<dynamic>(
        pathOrUrl,
        options: Options(responseType: ResponseType.plain),
      );
      _checkStatus(response.statusCode);
      return response.data?.toString() ?? '';
    });
  }

  Future<dynamic> getJson(
    String pathOrUrl, {
    Map<String, dynamic>? query,
  }) {
    return _guard(() async {
      final response = await _dio.get<dynamic>(
        pathOrUrl,
        queryParameters: query,
        options: Options(responseType: ResponseType.json),
      );
      _checkStatus(response.statusCode);
      return response.data;
    });
  }

  Future<dynamic> postJson(
    String path,
    Map<String, dynamic> body,
  ) {
    return _guard(() async {
      final response = await _dio.post<dynamic>(
        path,
        data: body,
        options: Options(
          responseType: ResponseType.json,
          headers: {
            'Content-Type': 'application/json; charset=utf-8',
            'X-Requested-With': 'XMLHttpRequest',
            if (!kIsWeb) 'Origin': AppConstants.baseurl,
            if (!kIsWeb) 'Referer': '${AppConstants.baseurl}/',
          },
        ),
      );
      _checkStatus(response.statusCode);
      return response.data;
    });
  }

  void _checkStatus(int? statusCode) {
    final code = statusCode ?? 0;
    if (code >= 200 && code < 300) return;
    if (code == 404) {
      throw AppException(
        'محتوا یافت نشد',
        type: ExceptionType.notFound,
      );
    }
    if (code >= 500) {
      throw AppException(
        'مشکل از سمت سرور',
        type: ExceptionType.server,
      );
    }
    throw AppException(
      'خطا در دریافت اطلاعات ($code)',
      type: ExceptionType.server,
    );
  }

  Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on AppException {
      rethrow;
    } on DioException catch (e) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          throw AppException(
            'اتصال زمان‌بر شد. دوباره تلاش کنید.',
            type: ExceptionType.timeout,
            originalError: e,
          );
        case DioExceptionType.connectionError:
        case DioExceptionType.badCertificate:
          throw AppException(
            'اتصال اینترنت خود را بررسی کنید.',
            type: ExceptionType.network,
            originalError: e,
          );
        case DioExceptionType.badResponse:
          if (e.response?.statusCode == 404) {
            throw AppException(
              'صفحه مورد نظر یافت نشد',
              type: ExceptionType.notFound,
              originalError: e,
            );
          }
          throw AppException(
            'سرور در دسترس نیست',
            type: ExceptionType.server,
            originalError: e,
          );
        default:
          throw AppException(
            'خطایی رخ داده است',
            type: ExceptionType.unknown,
            originalError: e,
          );
      }
    } catch (e) {
      throw AppException(
        'خطایی رخ داده است',
        type: ExceptionType.unknown,
        originalError: e,
      );
    }
  }
}
