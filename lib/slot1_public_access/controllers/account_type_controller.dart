import 'package:flutter/widgets.dart';

import '../../app/app_routes.dart';
import '../../shared/utils/page_opener.dart';
import '../models/account_type.dart';

/// Keeps the selected account type and handles the screen's navigation.
class AccountTypeController extends ChangeNotifier {
  AccountTypeController(this._navigator) : _pages = PageOpener(_navigator);

  final NavigatorState _navigator;
  final PageOpener _pages;

  AccountType _selectedType = AccountType.reportingUser;

  AccountType get selectedType => _selectedType;

  void selectType(AccountType type) {
    if (type == _selectedType) return;

    _selectedType = type;
    notifyListeners();
  }

  void goBack() => _navigator.maybePop();

  /// Opens the login page for the selected account type.
  Future<void> continueToLogin() {
    return _pages.open(switch (_selectedType) {
      AccountType.reportingUser => AppRoutes.reportingUserLogin,
      AccountType.authorizedPersonnel => AppRoutes.authorizedPersonnelLogin,
    });
  }

  Future<void> createAccount() => _pages.open(AppRoutes.register);
}
