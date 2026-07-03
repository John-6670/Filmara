import 'package:flutter/material.dart';

import '../data/models/home/home_data.dart';
import '../presenters/home_presenter.dart';
import '../core/exceptions/app_exception.dart';
import '../core/services/cache_service.dart';

class HomeProvider extends ChangeNotifier {
  final HomePresenter presenter;
  final CacheService cacheService;

  HomeProvider(this.presenter, this.cacheService);

  bool _isLoading = true;
  String? _error;
  HomeData? _homeData;
  bool _isFromCache = false;

  bool get isLoading => _isLoading;
  String? get error => _error;
  HomeData? get homeData => _homeData;
  bool get isFromCache => _isFromCache;

  Future<void> loadHome() async {
    _isLoading = true;
    _error = null;
    _isFromCache = false;

    notifyListeners();

    try {
      _homeData = await presenter.loadHome();
    } catch (e) {
      if (e is AppException &&
          (e.type == ExceptionType.network ||
              e.type == ExceptionType.server ||
              e.type == ExceptionType.timeout)) {
        // Attempt to load from cache
        final cached = cacheService.getCachedHome();
        if (cached != null) {
          _homeData = cached;
          _isFromCache = true;
          _error = 'اتصال اینترنت برقرار نیست. داده‌های ذخیره شده نمایش داده می‌شوند.';
        } else {
          // No cache available, show the error
          _error = e.message;
          _homeData = null;
        }
      } else {
        // Other errors (parsing, etc.) – treat as fatal
        _error = e is AppException ? e.message : 'خطایی رخ داده است.';
        _homeData = null;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    final oldData = _homeData;
    final oldError = _error;
    _error = null;
    _isFromCache = false;
    notifyListeners();

    try {
      _homeData = await presenter.loadHomeNew();
    } catch (e) {
      if (e is AppException &&
          (e.type == ExceptionType.network ||
              e.type == ExceptionType.server ||
              e.type == ExceptionType.timeout)) {
        // If cache is available, keep old data and set a mild error
        if (oldData != null) {
          _homeData = oldData;
          _isFromCache = true;
          _error = 'بروزرسانی امکان‌پذیر نیست. نمایش داده‌های قبلی.';
        } else {
          _error = e.message;
          _homeData = null;
        }
      } else {
        _error = e is AppException ? e.message : 'خطایی رخ داده است.';
        // Keep old data if we had it
        _homeData ??= oldData;
      }
    } finally {
      notifyListeners();
    }
  }
}