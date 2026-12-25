import 'package:flutter/material.dart';
import 'package:filmara/data/models/user/user_activity.dart';
import 'package:filmara/core/services/user_activity_service.dart';

class UserActivityProvider extends ChangeNotifier {
  final UserActivityService _service;

  UserActivityProvider(this._service);

  List<WatchedItem> _watchedHistory = [];
  List<WatchlistItem> _watchlist = [];
  List<WatchlistItem> _favorites = [];
  bool _isLoading = false;
  String? _error;

  List<WatchedItem> get watchedHistory => _watchedHistory;
  List<WatchlistItem> get watchlist => _watchlist;
  List<WatchlistItem> get favorites => _favorites;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Load all user activity data
  Future<void> loadAll() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await Future.wait([
        _loadWatchedHistory(),
        _loadWatchlist(),
        _loadFavorites(),
      ]);
    } catch (e) {
      _error = 'خطا در بارگذاری اطلاعات کاربری';
      debugPrint('Error loading user activity: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadWatchedHistory({int limit = 20}) async {
    _watchedHistory = await _service.getWatchedHistory(limit: limit);
  }

  Future<void> _loadWatchlist() async {
    _watchlist = await _service.getWatchlist();
  }

  Future<void> _loadFavorites() async {
    _favorites = await _service.getFavorites();
  }

  // Watched methods
  Future<void> refreshWatchedHistory({int limit = 20}) async {
    await _loadWatchedHistory(limit: limit);
    notifyListeners();
  }

  Future<bool> isWatched(String storageKey) async {
    return _service.isWatched(storageKey);
  }

  Future<void> toggleWatched(String storageKey) async {
    await _service.toggleWatched(storageKey);
    await _loadWatchedHistory();
    notifyListeners();
  }

  // Watchlist methods
  Future<void> addToWatchlist(WatchlistItem item) async {
    await _service.addToWatchlist(item);
    await _loadWatchlist();
    notifyListeners();
  }

  Future<void> removeFromWatchlist(String mediaId) async {
    await _service.removeFromWatchlist(mediaId);
    await _loadWatchlist();
    notifyListeners();
  }

  Future<bool> isInWatchlist(String mediaId) async {
    return _service.isInWatchlist(mediaId);
  }

  // Favorites methods
  Future<void> addToFavorites(WatchlistItem item) async {
    await _service.addToFavorites(item);
    await _loadFavorites();
    notifyListeners();
  }

  Future<void> removeFromFavorites(String mediaId) async {
    await _service.removeFromFavorites(mediaId);
    await _loadFavorites();
    notifyListeners();
  }

  Future<bool> isFavorite(String mediaId) async {
    return _service.isFavorite(mediaId);
  }

  Future<void> clearWatchedHistory() async {
    await _service.clearWatchedHistory();
    _watchedHistory.clear();
    notifyListeners();
  }
}