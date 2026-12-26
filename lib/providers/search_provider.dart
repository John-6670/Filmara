import 'dart:async';

import 'package:flutter/material.dart';

import '../core/exceptions/app_exception.dart';
import '../data/models/media/cast.dart';
import '../data/models/media/media.dart';
import '../presenters/search_presenter.dart';

class SearchFilters {
  final String? type; // null | 'post' | 'series'
  final String? sort; // null | 'rating:desc' | 'modified_at:desc' | 'year:desc'
  final String? genre;
  final String? country;
  final bool dubbedOnly;
  final String? minYear;
  final String? maxYear;

  const SearchFilters({
    this.type,
    this.sort,
    this.genre,
    this.country,
    this.dubbedOnly = false,
    this.minYear,
    this.maxYear,
  });

  bool get hasActiveFilters =>
      (type != null && type!.isNotEmpty) ||
      (sort != null && sort!.isNotEmpty) ||
      (genre != null && genre!.isNotEmpty) ||
      (country != null && country!.isNotEmpty) ||
      dubbedOnly ||
      (minYear != null && minYear!.isNotEmpty) ||
      (maxYear != null && maxYear!.isNotEmpty);

  SearchFilters copyWith({
    String? type,
    bool clearType = false,
    String? sort,
    bool clearSort = false,
    String? genre,
    bool clearGenre = false,
    String? country,
    bool clearCountry = false,
    bool? dubbedOnly,
    String? minYear,
    bool clearMinYear = false,
    String? maxYear,
    bool clearMaxYear = false,
  }) {
    return SearchFilters(
      type: clearType ? null : (type ?? this.type),
      sort: clearSort ? null : (sort ?? this.sort),
      genre: clearGenre ? null : (genre ?? this.genre),
      country: clearCountry ? null : (country ?? this.country),
      dubbedOnly: dubbedOnly ?? this.dubbedOnly,
      minYear: clearMinYear ? null : (minYear ?? this.minYear),
      maxYear: clearMaxYear ? null : (maxYear ?? this.maxYear),
    );
  }
}

class SearchProvider extends ChangeNotifier {
  final SearchPresenter presenter;
  final Duration debounceDuration;

  SearchProvider(
    this.presenter, {
    this.debounceDuration = const Duration(milliseconds: 350),
  });

  Timer? _debounceTimer;
  String _query = '';
  SearchFilters _filters = const SearchFilters();

  bool _isLoading = false;
  String? _error;

  List<Media> _results = [];
  List<Cast> _people = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get query => _query;
  SearchFilters get filters => _filters;
  List<Media> get results => _results;
  List<Cast> get people => _people;

  void onQueryChanged(String query) {
    _query = query;
    _debounceTimer?.cancel();

    if (query.trim().isEmpty && !_filters.hasActiveFilters) {
      _results = [];
      _people = [];
      _error = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    _debounceTimer = Timer(debounceDuration, () {
      search(query);
    });
  }

  Future<void> search(String query) async {
    _debounceTimer?.cancel();
    _query = query;

    if (query.trim().isEmpty && !_filters.hasActiveFilters) {
      _results = [];
      _people = [];
      _error = null;
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final res = await presenter.searchAll(
        query,
        type: _filters.type,
        sort: _filters.sort,
        genre: _filters.genre,
        country: _filters.country,
        dubbed: _filters.dubbedOnly ? true : null,
        minYear: _filters.minYear,
        maxYear: _filters.maxYear,
      );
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

  Future<void> updateFilters(SearchFilters filters) async {
    _filters = filters;
    if (_query.trim().isEmpty && !_filters.hasActiveFilters) {
      _results = [];
      _people = [];
      _error = null;
      notifyListeners();
      return;
    }
    await search(_query);
  }

  Future<void> clearFilters() async {
    await updateFilters(const SearchFilters());
  }

  void clear() {
    _debounceTimer?.cancel();
    _query = '';
    _results = [];
    _people = [];
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
