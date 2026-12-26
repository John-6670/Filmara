import 'package:flutter/foundation.dart';

import '../core/exceptions/app_exception.dart';
import '../data/models/media/media.dart';
import '../data/repositories/media_repository.dart';

class BrowseProvider extends ChangeNotifier {
  final MediaRepository repository;

  BrowseProvider(this.repository);

  bool _isLoading = false;
  String? _error;
  List<Media> _items = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Media> get items => _items;

  Future<void> load({
    String? type,
    String? sort,
    bool? dubbed,
    String? genre,
    String? minYear,
    String? maxYear,
    int limit = 60,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _items = await repository.browseMedia(
        type: type,
        sort: sort,
        dubbed: dubbed,
        genre: genre,
        minYear: minYear,
        maxYear: maxYear,
        limit: limit,
      );
    } catch (e) {
      if (e is AppException) {
        _error = e.message;
      } else {
        _error = 'خطا در دریافت لیست عناوین';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
