import 'package:flutter/material.dart';

import '../data/models/media/media.dart';
import '../data/models/media/media_detail.dart';
import '../presenters/detail_presenter.dart';
import '../core/exceptions/app_exception.dart';
import '../core/services/user_activity_service.dart';

class DetailProvider extends ChangeNotifier {
  final DetailPresenter presenter;
  final UserActivityService? userActivityService;

  DetailProvider(this.presenter, {this.userActivityService});

  bool _isLoading = false;
  String? _error;
  MediaDetail? _detail;
  List<Media> _similarMedia = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  MediaDetail? get detail => _detail;
  List<Media> get similarMedia => _similarMedia;

  Future<void> loadDetails(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      _detail = null;
      _similarMedia = [];

      notifyListeners();

      _detail = await presenter.getDetails(
        url,
        postId: postId,
        type: type,
        seedMedia: seedMedia,
      );
      if (_detail != null) {
        _loadSimilarInBackground(_detail!);
      }
    } catch (e) {
      if (e is AppException) {
        _error = e.message;
      } else {
        _error = 'خطایی رخ داده است.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadSimilarInBackground(MediaDetail detail) async {
    try {
      final similar = await presenter.getSimilarMedia(detail);
      if (_detail?.url == detail.url) {
        _similarMedia = similar;
        notifyListeners();
      }
    } catch (_) {
      // Silently ignore recommendation errors.
    }
  }

  Future<void> refresh(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  }) async {
    try {
      _error = null;

      _detail = await presenter.getDetails(
        url,
        postId: postId,
        type: type,
        seedMedia: seedMedia,
      );
      notifyListeners();
    } catch (e) {
      if (e is AppException) {
        _error = e.message;
      } else {
        _error = 'خطایی رخ داده است.';
      }
      notifyListeners();
    }
  }

  Future<void> cacheClear() async {
    await presenter.cacheClear();
  }
  // Mark media as watched (called when user plays/downloads/copies)
  Future<void> markAsWatched({
    required String mediaUrl,
    required String mediaTitle,
    String? mediaPoster,
    required String mediaType,
    String? episodeId,
  }) async {
    if (userActivityService == null) return;

    try {
      await userActivityService!.markWatched(
        mediaUrl: mediaUrl,
        mediaTitle: mediaTitle,
        mediaPoster: mediaPoster,
        mediaType: mediaType,
        episodeId: episodeId,
      );
    } catch (e) {
      // Silently fail - watched tracking is optional
      debugPrint('Error marking as watched: $e');
    }
  }

  // Check if media is already watched
  Future<bool> isWatched(String mediaId, {String? episodeId}) async {
    if (userActivityService == null) return false;
    final key = episodeId != null ? '$mediaId#$episodeId' : mediaId;
    return userActivityService!.isWatched(key);
  }

  // Toggle watched status (for Profile screen)
  Future<void> toggleWatched(String storageKey) async {
    if (userActivityService == null) return;
    try {
      await userActivityService!.toggleWatched(storageKey);
    } catch (e) {
      debugPrint('Error toggling watched: $e');
    }
  }
}
