import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/app_exception.dart';
import '../../shared/utils/page_opener.dart';
import '../../shared/utils/personnel_tabs.dart';
import '../../shared/widgets/personnel_bottom_nav.dart';
import '../models/search_result.dart';
import '../services/search_source.dart';

/// Handles Search Reports: look for Verified reports in every city, then open
/// one. The server limits what another city's report shows.
class SearchReportsController extends ChangeNotifier {
  SearchReportsController(
    NavigatorState navigator, {
    this._source = const SearchSource(),
  }) : _navigator = navigator,
       _pages = PageOpener(navigator),
       _tabs = PersonnelTabs(navigator);

  final SearchSource _source;
  final NavigatorState _navigator;
  final PageOpener _pages;
  final PersonnelTabs _tabs;

  String _query = '';
  SearchField _field = SearchField.all;
  List<SearchResult> _results = const [];
  bool _isLoading = false;
  bool _isDisposed = false;
  String? _error;

  /// Only the newest search may show its result.
  int _searchId = 0;

  String get query => _query;
  SearchField get field => _field;
  List<SearchResult> get results => _results;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Whether a search has been made, so "No reports found" can be shown.
  bool get hasSearched => _query.trim().isNotEmpty;

  void setField(SearchField field) {
    if (field == _field) return;
    _field = field;
    search(_query);
  }

  Future<void> search(String query) async {
    _query = query;
    final int id = ++_searchId;
    if (query.trim().isEmpty) {
      _results = const [];
      _isLoading = false;
      _error = null;
      notifyListeners();
      return;
    }
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final List<SearchResult> found = await _source.search(query, _field);
      if (id != _searchId || _isDisposed) return;
      _results = found;
    } on AppException catch (e) {
      if (id != _searchId || _isDisposed) return;
      _results = const [];
      _error = e.message;
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Opens the report: the full view in the officer's city, the limited view
  /// elsewhere. The server decides which.
  Future<void> openReport(SearchResult result) =>
      _pages.open(AppRoutes.reportAccess, arguments: result.reference);

  void goBack() => _navigator.maybePop();

  /// A tab of the bottom bar or side rail.
  void openTab(PersonnelTab tab) => _tabs.open(tab);

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
