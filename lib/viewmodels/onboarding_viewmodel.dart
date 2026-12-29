import 'package:flutter/foundation.dart';

class OnboardingViewModel extends ChangeNotifier {
  int _currentPage = 0;
  int get currentPage => _currentPage;

  final int _totalPages = 2;
  int get totalPages => _totalPages;

  bool get isFirstPage => _currentPage == 0;
  bool get isLastPage => _currentPage == _totalPages - 1;

  void setPage(int page) {
    if (page >= 0 && page < _totalPages) {
      _currentPage = page;
      notifyListeners();
    }
  }

  void nextPage() {
    if (_currentPage < _totalPages - 1) {
      _currentPage++;
      notifyListeners();
    }
  }

  void previousPage() {
    if (_currentPage > 0) {
      _currentPage--;
      notifyListeners();
    }
  }

  void reset() {
    _currentPage = 0;
    notifyListeners();
  }
}
