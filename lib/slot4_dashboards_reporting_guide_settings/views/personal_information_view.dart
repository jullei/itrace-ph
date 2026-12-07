import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/utils/reporting_tabs.dart';
import '../../shared/widgets/reporting_bottom_nav.dart';
import '../../slot1_public_access/models/account_options.dart';
import '../../slot1_public_access/utils/form_rules.dart';
import '../../slot1_public_access/utils/grouped_digits_formatter.dart';
import '../../slot1_public_access/views/widgets/auth_text_field.dart';
import '../../slot1_public_access/views/widgets/form_parts.dart';
import '../controllers/personal_information_controller.dart';
import '../models/reporting_profile.dart';
import '../services/reporting_profile_source.dart';
import 'widgets/profile_parts.dart';
import 'widgets/slot4_colors.dart';
import 'widgets/slot4_page.dart';

/// Figma 4.14 Personal Information, 4.15 validation and 4.16 Discard
/// changes? (Final Paper 2.3.4.3). An expired session (4.18) closes it.
class PersonalInformationView extends StatefulWidget {
  const PersonalInformationView({super.key, this.profile, this.source});

  /// The profile Profile & Settings already loaded. Without it the page
  /// reads it first.
  final ReportingProfile? profile;

  /// Replaces the app's data source, for tests.
  final ReportingProfileSource? source;

  @override
  State<PersonalInformationView> createState() =>
      _PersonalInformationViewState();
}

class _PersonalInformationViewState extends State<PersonalInformationView> {
  late final PersonalInformationController _controller;

  /// Names fit the database's 50 characters. Not const: this formatter
  /// has no const constructor.
  static final List<TextInputFormatter> _nameLimit = [
    LengthLimitingTextInputFormatter(50),
  ];

  @override
  void initState() {
    super.initState();
    _controller = PersonalInformationController(
      Navigator.of(context),
      profile: widget.profile,
      source: widget.source,
      onMessage: _showMessage,
    );
    if (widget.profile == null) _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirmDiscard() => ConfirmSheet.show(
    context,
    title: 'Discard changes?',
    message: "Your edits to Personal Information won't be saved.",
    confirmLabel: 'Discard',
    cancelLabel: 'Keep Editing',
  );

  void _leave() => _controller.leave(confirmDiscard: _confirmDiscard);

  /// A tab in the side rail (wide windows): asks first when there are
  /// unsaved changes, as Back does.
  Future<void> _openTab(ReportingTab tab) async {
    if (_controller.hasChanges && !await _confirmDiscard()) return;
    if (mounted) ReportingTabs(Navigator.of(context)).open(tab);
  }

  /// Wide windows: the same fields, two per row.
  Widget _wideForm(ReportingProfile profile) {
    final List<Widget> f = _form(profile);
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.lg,
      children: [
        Expanded(child: a),
        Expanded(child: b),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        f[0],
        pair(f[1], f[2]),
        pair(f[3], f[4]),
        f[5],
        f[6],
        f[7],
        pair(f[8], f[9]),
        f[10],
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: f[11],
          ),
        ),
      ],
    );
  }

  void _save() {
    FocusManager.instance.primaryFocus?.unfocus();
    _controller.save();
  }

  Future<void> _pick(
    String title,
    List<String> options,
    String current,
    ValueChanged<String> onPicked,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final String? picked = await OptionSheet.show(
      context,
      title: title,
      options: options,
      current: current,
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      onPicked(picked);
    }
  }

  /// The calendar, as on Create Account: a wheel on iPhone.
  Future<void> _pickBirthdate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final DateTime now = DateTime.now();
    final DateTime first = DateTime(1900);
    final DateTime? typed = FormRules.parseBirthdate(_controller.birthdate.text);
    final bool typedFits =
        typed != null && !typed.isBefore(first) && !typed.isAfter(now);
    final DateTime initial = typedFits
        ? typed
        : DateTime(now.year - 18, now.month);
    final DateTime? picked = Theme.of(context).platform == TargetPlatform.iOS
        ? await _pickDateWheel(initial, first, now)
        : await showDatePicker(
            context: context,
            initialDate: initial,
            firstDate: first,
            lastDate: now,
            initialEntryMode: DatePickerEntryMode.calendarOnly,
          );
    if (picked != null) _controller.selectBirthdate(picked);
  }

  Future<DateTime?> _pickDateWheel(
    DateTime initial,
    DateTime first,
    DateTime last,
  ) {
    DateTime selected = initial;
    return showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CupertinoButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: AppType.body.copyWith(color: AppColors.textMuted),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Birthdate',
                    textAlign: TextAlign.center,
                    style: AppType.section.copyWith(color: AppColors.textDark),
                  ),
                ),
                CupertinoButton(
                  onPressed: () => Navigator.of(context).pop(selected),
                  child: Text(
                    'Done',
                    style: AppType.bodyStrong.copyWith(
                      color: AppColors.burgundy,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: 216,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                dateOrder: DatePickerDateOrder.mdy,
                initialDateTime: initial,
                minimumDate: first,
                maximumDate: last,
                onDateTimeChanged: (date) => selected = date,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => PopScope(
        canPop: !_controller.hasChanges || _controller.isLeaving,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave();
        },
        child: Slot4Page(
          title: 'Personal Information',
          onBack: _leave,
          railTab: ReportingTab.profile,
          onRailTab: _openTab,
          wideMaxWidth: 880,
          wideCard: true,
          wideBody: _controller.state == PersonalInformationLoad.loaded
              ? _wideForm(_controller.profile!)
              : null,
          gap: AppSpacing.md,
          footer: [
            if (_controller.state == PersonalInformationLoad.loaded)
              FormButton(
                label: 'Save changes',
                isLoading: _controller.isSaving,
                onPressed: _controller.canSave ? _save : null,
              ),
          ],
          children: switch (_controller.state) {
            PersonalInformationLoad.loading => const [
              Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            PersonalInformationLoad.failed => [
              ProfileLoadError(onRetry: _controller.load),
            ],
            PersonalInformationLoad.loaded => _form(_controller.profile!),
          },
        ),
      ),
    );
  }

  List<Widget> _form(ReportingProfile profile) {
    final PersonalInformationController c = _controller;
    return [
      Column(
        children: [
          InitialsAvatar(initials: c.initials, size: 80),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Your profile photo shows your initials.',
            textAlign: TextAlign.center,
            style: AppType.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
      _field(
        PersonalField.firstName,
        label: 'First name',
        controller: c.firstName,
        hint: 'Enter your first name',
        isRequired: true,
        isName: true,
      ),
      _field(
        PersonalField.middleName,
        label: 'Middle name (optional)',
        controller: c.middleName,
        hint: 'Enter your middle name',
        isName: true,
      ),
      _field(
        PersonalField.surname,
        label: 'Surname',
        controller: c.surname,
        hint: 'Enter your surname',
        isRequired: true,
        isName: true,
      ),
      _field(
        PersonalField.city,
        label: 'City / Municipality (within NCR)',
        controller: c.city,
        hint: 'Select city or municipality',
        helper: "Changing your city doesn't move reports you already filed.",
        isRequired: true,
        readOnly: true,
        onTap: () => _pick(
          'City / Municipality',
          ncrCities,
          c.city.text,
          c.selectCity,
        ),
        trailing: const FieldIcon(Icons.expand_more_rounded),
      ),
      _birthdateAndSex(),
      const Divider(height: AppSpacing.md, color: Slot4Colors.line),
      Semantics(
        header: true,
        child: Text(
          'Contact details',
          style: AppType.bodyStrong.copyWith(color: AppColors.textDark),
        ),
      ),
      LockedField(label: 'Email address', value: profile.email),
      LockedField(label: 'Mobile number', value: profile.mobileNumber),
      Text(
        "Email and mobile can't be changed in the app. To update them, "
        'contact the Admin through the support email.',
        style: AppType.caption.copyWith(color: AppColors.textMuted),
      ),
      const SupportEmailCard(),
    ];
  }

  /// Side by side as in Figma; one under the other with large text.
  Widget _birthdateAndSex() {
    final PersonalInformationController c = _controller;
    final Widget birth = _field(
      PersonalField.birthdate,
      label: 'Birthdate',
      controller: c.birthdate,
      hint: 'MM / DD / YYYY',
      isRequired: true,
      keyboardType: TextInputType.number,
      inputFormatters: [GroupedDigitsFormatter.birthdate()],
      trailing: FieldIcon(
        Icons.calendar_today_outlined,
        label: 'Choose a date',
        onTap: _pickBirthdate,
      ),
    );
    final Widget sex = _field(
      PersonalField.sex,
      label: 'Sex',
      controller: c.sex,
      hint: 'Select sex',
      isRequired: true,
      readOnly: true,
      onTap: () => _pick('Sex', sexOptions, c.sex.text, c.selectSex),
      trailing: const FieldIcon(Icons.expand_more_rounded),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
        if (isLargeText || constraints.maxWidth < 330) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [birth, sex],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Expanded(child: birth),
            Expanded(child: sex),
          ],
        );
      },
    );
  }

  Widget _field(
    PersonalField field, {
    required String label,
    required TextEditingController controller,
    required String hint,
    bool isRequired = false,
    String? helper,
    bool isName = false,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return AuthTextField(
      label: label,
      controller: controller,
      hint: hint,
      isRequired: isRequired,
      helper: helper,
      error: _controller.errorOf(field),
      keyboardType: keyboardType ?? (isName ? TextInputType.name : null),
      textCapitalization: isName
          ? TextCapitalization.words
          : TextCapitalization.none,
      textInputAction: TextInputAction.next,
      inputFormatters: inputFormatters ?? (isName ? _nameLimit : null),
      readOnly: readOnly,
      onTap: onTap,
      trailing: trailing,
    );
  }
}
