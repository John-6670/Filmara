import 'package:flutter/material.dart';

import '../data/models/media/media.dart';
import '../data/models/media/media_detail.dart';
import '../presenters/detail_presenter.dart';
import '../core/exceptions/app_exception.dart';

class DetailProvider extends ChangeNotifier {
  final DetailPresenter presenter;

  DetailProvider(this.presenter);

  bool _isLoading = false;
  String? _error;
  MediaDetail? _detail;

  bool get isLoading => _isLoading;
  String? get error => _error;
  MediaDetail? get detail => _detail;

  Future<void> loadDetails(
    String url, {
    int? postId,
    String? type,
    Media? seedMedia,
  }) async {
    try {
      _isLoading = true;
      _error = null;

      notifyListeners();

      _detail = await presenter.getDetails(
        url,
        postId: postId,
        type: type,
        seedMedia: seedMedia,
      );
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
}
