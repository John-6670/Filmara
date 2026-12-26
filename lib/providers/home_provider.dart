import 'package:flutter/material.dart';

import '../data/models/home/home_data.dart';
import '../data/models/media/media.dart';
import '../data/models/user/user_activity.dart';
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
  List<Media> _recommendations = [];
  bool _recommendationsRequested = false;
  List<WatchedItem>? _lastWatched;
  List<WatchlistItem>? _lastFavorites;

  bool get isLoading => _isLoading;
  String? get error => _error;
  HomeData? get homeData => _homeData;
  bool get isFromCache => _isFromCache;
  List<Media> get recommendations => _recommendations;

  Future<void> loadRecommendations(
    List<WatchedItem> watched,
    List<WatchlistItem> favorites, {
    bool force = false,
  }) async {
    _lastWatched = watched;
    _lastFavorites = favorites;
    if (watched.length + favorites.length < 3) {
      _recommendations = [];
      _recommendationsRequested = false;
      notifyListeners();
      return;
    }
    if (_recommendationsRequested && !force) return;
    _recommendationsRequested = true;
    try {
      final list = await presenter.loadRecommendations(watched, favorites);
      _recommendations = list;
      notifyListeners();
    } catch (_) {
      // Non-critical offline-first rail.
    }
  }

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

  Future<void> refresh({
    List<WatchedItem>? watched,
    List<WatchlistItem>? favorites,
  }) async {
    final oldData = _homeData;
    _error = null;
    _isFromCache = false;
    _recommendationsRequested = false;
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
      final effectiveWatched = watched ?? _lastWatched;
      final effectiveFavorites = favorites ?? _lastFavorites;
      if (effectiveWatched != null && effectiveFavorites != null) {
        await loadRecommendations(
          effectiveWatched,
          effectiveFavorites,
          force: true,
        );
      } else {
        _recommendations = [];
      }
      notifyListeners();
    }
  }
}