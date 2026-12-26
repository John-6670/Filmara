import 'package:flutter/material.dart';

import '../core/exceptions/app_exception.dart';
import '../data/models/media/cast.dart';
import '../data/models/media/media.dart';
import '../presenters/search_presenter.dart';

class SearchProvider extends ChangeNotifier {
  final SearchPresenter presenter;

  SearchProvider(this.presenter);

  bool _isLoading = false;
  String? _error;

  List<Media> _results = [];
  List<Cast> _people = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Media> get results => _results;
  List<Cast> get people => _people;

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      _results = [];
      _people = [];
      notifyListeners();
      return;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final res = await presenter.searchAll(query);
      _results = res.media;
      _people = res.people;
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

  void clear() {
    _results = [];
    _people = [];
    notifyListeners();
  }
}
