import 'package:flutter/material.dart';

import '../core/exceptions/app_exception.dart';
import '../data/models/media/person_detail.dart';
import '../data/repositories/media_repository.dart';

class PersonProvider extends ChangeNotifier {
  final MediaRepository repository;

  PersonProvider(this.repository);

  bool _isLoading = false;
  String? _error;
  PersonDetail? _person;

  bool get isLoading => _isLoading;
  String? get error => _error;
  PersonDetail? get person => _person;

  Future<void> loadPerson(String url) async {
    try {
      _isLoading = true;
      _error = null;
      _person = null;
      notifyListeners();

      _person = await repository.getPersonDetail(url);
    } catch (e) {
      if (e is AppException) {
        _error = e.message;
      } else {
        _error = 'خطا در دریافت اطلاعات بازیگر';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
