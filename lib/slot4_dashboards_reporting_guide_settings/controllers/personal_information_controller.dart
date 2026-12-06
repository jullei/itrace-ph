import 'package:flutter/widgets.dart';

import '../../slot1_public_access/models/account.dart';
import '../../slot1_public_access/services/account_service.dart';
import '../../slot1_public_access/utils/form_rules.dart';
import '../models/reporting_profile.dart';
import '../services/reporting_profile_source.dart';
import '../services/signed_in_reporting_user.dart';
import 'reporting_session_end.dart';

/// The fields of Personal Information that can be changed.
enum PersonalField { firstName, middleName, surname, city, birthdate, sex }

/// Where the form's data is, when it was not handed over by Profile &
/// Settings.
enum PersonalInformationLoad { loading, loaded, failed }

/// Personal Information (Final Paper 2.3.4.3, Figma 4.14–4.18).
///
/// The fields follow the rules and messages of Create Account (Final Paper
/// 2.3.1.4). Save changes stays disabled until a field changes. A
/// successful save closes the page with the saved profile.
class PersonalInformationController extends ChangeNotifier {
  PersonalInformationController(
    this._navigator, {
    ReportingProfile? profile,
    ReportingProfileSource? source,
    AccountService? accounts,
    DateTime Function()? clock,
    this.onMessage,
  }) : _source = source ?? reportingProfileSource,
       _end = ReportingSessionEnd(_navigator, accounts: accounts),
       _clock = clock ?? DateTime.now {
    for (final TextEditingController field in _fields) {
      field.addListener(_onEdited);
    }
    if (profile != null) _show(profile);
  }

  /// Shows a short message at the bottom of the screen.
  final ValueChanged<String>? onMessage;

  final NavigatorState _navigator;
  final ReportingProfileSource _source;
  final ReportingSessionEnd _end;
  final DateTime Function() _clock;

  final TextEditingController firstName = TextEditingController();
  final TextEditingController middleName = TextEditingController();
  final TextEditingController surname = TextEditingController();
  final TextEditingController city = TextEditingController();

  /// "MM / DD / YYYY", as on Create Account.
  final TextEditingController birthdate = TextEditingController();
  final TextEditingController sex = TextEditingController();

  List<TextEditingController> get _fields => [
    firstName,
    middleName,
    surname,
    city,
    birthdate,
    sex,
  ];

  PersonalInformationLoad _state = PersonalInformationLoad.loading;
  ReportingProfile? _saved;
  final Map<PersonalField, String> _errors = {};
  bool _isSaving = false;
  bool _isLeaving = false;
  bool _isAsking = false;
  bool _isDisposed = false;

  PersonalInformationLoad get state => _state;

  /// The profile as it was last saved, or null until it loads.
  ReportingProfile? get profile => _saved;

  String? errorOf(PersonalField field) => _errors[field];

  /// True while the details are saved. The button shows a spinner.
  bool get isSaving => _isSaving;

  /// True once the user chose to leave; the page may close.
  bool get isLeaving => _isLeaving;

  /// True when a field differs from what was saved.
  bool get hasChanges {
    final ReportingProfile? saved = _saved;
    if (saved == null) return false;
    final PersonalInformation details = saved.details;
    final DateTime? savedBirthdate = details.birthdate;
    return firstName.text.trim() != details.firstName.trim() ||
        middleName.text.trim() != details.middleName.trim() ||
        surname.text.trim() != details.surname.trim() ||
        city.text != details.city ||
        sex.text != details.sex ||
        birthdate.text.trim() !=
            (savedBirthdate == null
                ? ''
                : FormRules.formatBirthdate(savedBirthdate));
  }

  /// Save changes stays disabled until a field is changed (Figma 4.14).
  bool get canSave => hasChanges && !_isSaving;

  /// "GL": the initials of the name as typed, or as saved while a name
  /// field is empty.
  String get initials {
    final String first = firstName.text.trim();
    final String last = surname.text.trim();
    if (first.isNotEmpty && last.isNotEmpty) {
      return AccountProfile.initialsOf('$first $last');
    }
    return _saved?.initials ?? '';
  }

  /// Reads the profile when the page was opened without one.
  Future<void> load() async {
    _state = PersonalInformationLoad.loading;
    _notify();
    try {
      _show(await _source.load(SignedInReportingUser.current));
    } on ProfileSessionExpired {
      await _end.sessionExpired();
      return;
    } catch (_) {
      _state = PersonalInformationLoad.failed;
    }
    _notify();
  }

  void _show(ReportingProfile profile) {
    _saved = profile;
    final PersonalInformation details = profile.details;
    final DateTime? birth = details.birthdate;
    firstName.text = details.firstName;
    middleName.text = details.middleName;
    surname.text = details.surname;
    city.text = details.city;
    birthdate.text = birth == null ? '' : FormRules.formatBirthdate(birth);
    sex.text = details.sex;
    _state = PersonalInformationLoad.loaded;
  }

  void selectCity(String value) => city.text = value;
  void selectSex(String value) => sex.text = value;
  void selectBirthdate(DateTime value) =>
      birthdate.text = FormRules.formatBirthdate(value);

  /// Checks the fields as Create Account does, then saves. Every edit is
  /// kept when a check fails (Figma 4.15).
  Future<void> save() async {
    final ReportingProfile? saved = _saved;
    if (saved == null || !canSave) return;
    _errors.clear();
    _check();
    if (_errors.isNotEmpty) {
      _notify();
      return;
    }

    _isSaving = true;
    _notify();
    final ReportingProfile result;
    try {
      result = await _source.savePersonalInformation(
        saved,
        PersonalInformation(
          firstName: firstName.text.trim(),
          middleName: middleName.text.trim(),
          surname: surname.text.trim(),
          city: city.text,
          birthdate: FormRules.parseBirthdate(birthdate.text),
          sex: sex.text,
        ),
      );
    } on ProfileSessionExpired {
      // The form closes; what was typed is not kept (Figma 4.18).
      _isLeaving = true;
      await _end.sessionExpired();
      return;
    } on ProfileFailure catch (failure) {
      _isSaving = false;
      _notify();
      onMessage?.call(failure.message);
      return;
    } catch (_) {
      // Every edit stays, so the user can try again.
      _isSaving = false;
      _notify();
      onMessage?.call(connectionProblemMessage);
      return;
    }
    if (_isDisposed) return;
    _isLeaving = true;
    _notify();
    _navigator.pop(result);
  }

  /// Back. With unsaved changes, [confirmDiscard] asks first (Figma 4.16):
  /// Discard closes the page, Keep Editing stays. Ignored while saving, so
  /// a save that is on its way is not lost.
  Future<void> leave({required Future<bool> Function() confirmDiscard}) async {
    if (_isLeaving || _isSaving || _isAsking) return;
    if (hasChanges) {
      _isAsking = true;
      final bool discard = await confirmDiscard();
      _isAsking = false;
      if (!discard) return;
    }
    if (_isDisposed || _isLeaving) return;
    _isLeaving = true;
    _notify();
    _navigator.pop();
  }

  /// The checks and messages of Create Account (Figma 1.3.2–1.3.8).
  void _check() {
    void need(TextEditingController field, PersonalField key, String message) {
      if (field.text.trim().isEmpty) _errors[key] = message;
    }

    need(firstName, PersonalField.firstName, 'Enter your first name.');
    need(surname, PersonalField.surname, 'Enter your surname.');
    need(city, PersonalField.city, 'Select your city or municipality.');
    need(birthdate, PersonalField.birthdate, 'Select your birthdate.');
    need(sex, PersonalField.sex, 'Select an option.');

    for (final (field, key) in [
      (firstName, PersonalField.firstName),
      (middleName, PersonalField.middleName),
      (surname, PersonalField.surname),
    ]) {
      final String value = field.text.trim();
      if (value.isNotEmpty && !FormRules.isName(value)) {
        _errors[key] = 'Use letters only.';
      }
    }

    if (birthdate.text.trim().isNotEmpty) {
      final String? problem = _birthdateProblem();
      if (problem != null) _errors[PersonalField.birthdate] = problem;
    }
  }

  String? _birthdateProblem() {
    final DateTime? date = FormRules.parseBirthdate(birthdate.text);
    if (date == null || date.year < 1900) return 'Ensure birthdate is valid.';
    final DateTime now = _clock();
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (date.isAfter(today)) return 'Birthdate can’t be in the future.';
    if (FormRules.age(date, today) < 18) {
      return 'You must be at least 18 years old to register.';
    }
    return null;
  }

  void _onEdited() => _notify();

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    for (final TextEditingController field in _fields) {
      field.removeListener(_onEdited);
      field.dispose();
    }
    super.dispose();
  }
}
