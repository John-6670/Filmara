import 'package:flutter/material.dart';

import '../data/models/media/media.dart';
import '../presenters/search_presenter.dart';

class SearchProvider extends ChangeNotifier {
  final SearchPresenter presenter;

  SearchProvider(this.presenter);

  bool _isLoading = false;
  String? _error;

  List<Media> _results = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Media> get results => _results;

  Future<void> search(String query) async {
    if (query.trim().isEmpty) {
      _results = [];
      notifyListeners();
      return;
    }

    try {
      _isLoading = true;
      _error = null;

      notifyListeners();

      _results = await presenter.search(query);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _results = [];
    notifyListeners();
  }
}