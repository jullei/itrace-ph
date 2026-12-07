import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_motion.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../controllers/register_controller.dart';
import '../models/account_options.dart';
import '../utils/form_rules.dart';
import '../utils/grouped_digits_formatter.dart';
import 'widgets/auth_page.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/form_banner.dart';
import 'widgets/form_parts.dart';
import 'widgets/password_rule_list.dart';

/// Figma 1.3 Create Account (1.3.1–1.3.8).
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  late final RegisterController _controller;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = RegisterController(Navigator.of(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final bool showsBanner = await _controller.createAccount();
    if (!mounted) return;
    // The banner is at the top of a long form: scroll up to it.
    if (showsBanner && _scroll.hasClients) {
      await _scroll.animateTo(
        0,
        duration: AppMotion.slow,
        curve: AppMotion.curve,
      );
    }
  }

  Future<void> _pickBirthdate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final DateTime now = DateTime.now();
    final DateTime first = DateTime(1900);
    final DateTime? typed = FormRules.parseBirthdate(
      _controller.birthdate.text,
    );
    // The picker only opens on a date inside its range.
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

  /// The iPhone date wheel in a sheet with Cancel and Done.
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

  Future<void> _pickFrom(
    String title,
    List<String> options,
    String current,
    ValueChanged<String> onPicked,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final String? picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      builder: (context) =>
          _OptionSheet(title: title, options: options, current: current),
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      onPicked(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => AuthPage(
        title: 'Create account',
        onBack: _controller.goBack,
        gap: AppSpacing.lg,
        scrollController: _scroll,
        // The main button stays in reach, above the keyboard when it is open.
        bottomBar: FormButton(
          label: 'Create account',
          isLoading: _controller.isBusy,
          onPressed: _createAccount,
        ),
        footer: [
          FooterLink(
            prompt: 'Already have an account?',
            action: 'Log in',
            onTap: _controller.logIn,
          ),
        ],
        children: [
          const AuthHeader(
            title: 'Join iTracePH',
            subtitle:
                'Create a Reporting User account. All fields are required '
                'except Middle name.',
          ),
          revealBanner(_controller.banner),
          AutofillGroup(child: _fields()),
          _preferences(),
          PrivacyCheckbox(
            value: _controller.acceptedPrivacy,
            onChanged: _controller.setAcceptedPrivacy,
            error: _controller.privacyError,
          ),
        ],
      ),
    );
  }

  Widget _fields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        _field(
          RegisterField.firstName,
          label: 'First Name',
          controller: _controller.firstName,
          hint: 'Enter your first name',
          isRequired: true,
          isName: true,
          autofillHints: const [AutofillHints.givenName],
        ),
        _field(
          RegisterField.middleName,
          label: 'Middle Name (optional)',
          controller: _controller.middleName,
          hint: 'Enter your middle name',
          isName: true,
          autofillHints: const [AutofillHints.middleName],
        ),
        _field(
          RegisterField.surname,
          label: 'Surname',
          controller: _controller.surname,
          hint: 'Enter your surname',
          isRequired: true,
          isName: true,
          autofillHints: const [AutofillHints.familyName],
        ),
        _field(
          RegisterField.birthdate,
          label: 'Birthdate',
          controller: _controller.birthdate,
          hint: 'MM / DD / YYYY',
          isRequired: true,
          keyboardType: TextInputType.number,
          inputFormatters: [GroupedDigitsFormatter.birthdate()],
          trailing: FieldIcon(
            Icons.calendar_today_outlined,
            label: 'Choose a date',
            onTap: _pickBirthdate,
          ),
        ),
        _field(
          RegisterField.sex,
          label: 'Sex',
          controller: _controller.sex,
          hint: 'Select sex',
          isRequired: true,
          readOnly: true,
          onTap: () => _pickFrom(
            'Sex',
            sexOptions,
            _controller.sex.text,
            _controller.selectSex,
          ),
          trailing: const FieldIcon(Icons.expand_more_rounded),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller.email,
          builder: (context, _, _) => _field(
            RegisterField.email,
            label: 'Personal Email Address',
            controller: _controller.email,
            hint: 'name@gmail.com',
            isRequired: true,
            keyboardType: TextInputType.emailAddress,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.email],
          ),
        ),
        _field(
          RegisterField.contactNumber,
          label: 'Contact Number',
          controller: _controller.contactNumber,
          hint: '09XX XXX XXXX',
          helper: '11-digit mobile number',
          isRequired: true,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          // Spaced as typed: 0917 123 4567.
          inputFormatters: [GroupedDigitsFormatter.contactNumber()],
        ),
        _field(
          RegisterField.city,
          label: 'City / Municipality',
          controller: _controller.city,
          hint: 'Select city or municipality',
          isRequired: true,
          readOnly: true,
          onTap: () => _pickFrom(
            'City / Municipality',
            ncrCities,
            _controller.city.text,
            _controller.selectCity,
          ),
          trailing: const FieldIcon(Icons.expand_more_rounded),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs + 2,
          children: [
            _field(
              RegisterField.password,
              label: 'Password',
              controller: _controller.password,
              focusNode: _controller.passwordFocus,
              hint: 'Create a password',
              isRequired: true,
              obscureText: !_controller.isPasswordVisible,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.newPassword],
              trailing: ShowPasswordToggle(
                isVisible: _controller.isPasswordVisible,
                onToggle: _controller.togglePassword,
                controller: _controller.password,
                inputFocusNode: _controller.passwordFocus,
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller.password,
              builder: (context, value, _) =>
                  PasswordRuleList(password: value.text),
            ),
          ],
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller.confirmPassword,
          builder: (context, value, _) => _field(
            RegisterField.confirmPassword,
            label: 'Confirm Password',
            controller: _controller.confirmPassword,
            focusNode: _controller.confirmPasswordFocus,
            hint: 'Re-enter password',
            isRequired: true,
            obscureText: !_controller.isConfirmVisible,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            trailing: value.text.isEmpty
                ? null
                : ShowPasswordToggle(
                    isVisible: _controller.isConfirmVisible,
                    onToggle: _controller.toggleConfirm,
                    controller: _controller.confirmPassword,
                    inputFocusNode: _controller.confirmPasswordFocus,
                  ),
          ),
        ),
      ],
    );
  }

  /// Notification preferences (Figma "Frame 31").
  Widget _preferences() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Notification preferences',
            style: AppType.section.copyWith(color: AppColors.textDark),
          ),
        ),
        Text(
          'Optional. Both are off by default and can be changed later in '
          'Settings.',
          style: AppType.caption.copyWith(color: AppColors.textMuted),
        ),
        ToggleCard(
          title: 'Push notifications',
          description:
              'Report status updates, scam alerts, safety advisories, '
              'fraud-prevention tips, and system announcements.',
          value: _controller.pushNotifications,
          onChanged: _controller.setPushNotifications,
        ),
        ToggleCard(
          title: 'Email notifications',
          description: 'Receive the same updates by email.',
          value: _controller.emailNotifications,
          onChanged: _controller.setEmailNotifications,
        ),
      ],
    );
  }

  Widget _field(
    RegisterField field, {
    required String label,
    required TextEditingController controller,
    required String hint,
    FocusNode? focusNode,
    bool isRequired = false,
    String? helper,
    bool isName = false,
    TextInputType? keyboardType,
    TextInputAction textInputAction = TextInputAction.next,
    Iterable<String>? autofillHints,
    List<TextInputFormatter>? inputFormatters,
    bool obscureText = false,
    bool enableSuggestions = true,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return AuthTextField(
      label: label,
      controller: controller,
      focusNode: focusNode,
      hint: hint,
      isRequired: isRequired,
      helper: helper,
      error: _controller.errorOf(field),
      highlighted: _controller.isHighlighted(field),
      keyboardType: keyboardType ?? (isName ? TextInputType.name : null),
      textCapitalization: isName
          ? TextCapitalization.words
          : TextCapitalization.none,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      obscureText: obscureText,
      enableSuggestions: enableSuggestions,
      readOnly: readOnly,
      onTap: onTap,
      trailing: trailing,
    );
  }
}

/// A list to pick from, shown from the bottom. The current choice is
/// marked with a check.
class _OptionSheet extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.current,
  });

  final String title;
  final List<String> options;
  final String current;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.xs,
            ),
            child: Text(
              title,
              style: AppType.section.copyWith(color: AppColors.textDark),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              children: [
                for (final option in options)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.page,
                    ),
                    title: Text(
                      option,
                      style: AppType.input.copyWith(
                        color: option == current
                            ? AppColors.burgundy
                            : AppColors.textDark,
                      ),
                    ),
                    trailing: option == current
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.burgundy,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(option),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
