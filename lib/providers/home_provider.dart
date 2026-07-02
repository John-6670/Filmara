import 'package:flutter/material.dart';

import '../data/models/home/home_data.dart';
import '../presenters/home_presenter.dart';
import '../core/exceptions/app_exception.dart';

class HomeProvider extends ChangeNotifier {
  final HomePresenter presenter;

  HomeProvider(this.presenter);

  bool _isLoading = true;
  String? _error;
  HomeData? _homeData;

  bool get isLoading => _isLoading;
  String? get error => _error;
  HomeData? get homeData => _homeData;

  Future<void> loadHome() async {
    try {
      _isLoading = true;
      _error = null;

      notifyListeners();

      _homeData = await presenter.loadHome();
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

  Future<void> refresh() async {
    try {
      _error = null;

      _homeData = await presenter.loadHomeNew();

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
}