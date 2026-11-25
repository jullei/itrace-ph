import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_constants.dart';
import '../../shared/constants/app_text_styles.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/page_top_bar.dart';
import '../controllers/account_type_controller.dart';
import '../models/account_type.dart';
import 'widgets/account_type_card.dart';

/// Figma 1.6 Choose Account Type.
class AccountTypeView extends StatefulWidget {
  const AccountTypeView({super.key});

  @override
  State<AccountTypeView> createState() => _AccountTypeViewState();
}

class _AccountTypeViewState extends State<AccountTypeView> {
  static const SizedBox _gap = SizedBox(height: 12.66);

  late final AccountTypeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AccountTypeController(Navigator.of(context));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Fills the screen, and scrolls if the screen is too short.
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.screenPadding,
                  8.44,
                  AppConstants.screenPadding,
                  16.88,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageTopBar(title: 'Log in', onBack: _controller.goBack),
                    _gap,
                    Text(
                      'Who is logging in?',
                      style: AppTextStyles.heading.copyWith(
                        color: AppColors.textDark,
                      ),
                    ),
                    _gap,
                    Text(
                      'Choose your account type to continue.',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    _buildCards(),
                    _gap,
                    // Pushes the button to the bottom.
                    const Spacer(),
                    _gap,
                    AppButton(
                      label: 'Continue',
                      onPressed: _controller.continueToLogin,
                    ),
                    _gap,
                    _CreateAccountLink(onTap: _controller.createAccount),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCards() {
    // Rebuilds the cards when the selection changes.
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final type in AccountType.values) ...[
            _gap,
            AccountTypeCard(
              type: type,
              isSelected: type == _controller.selectedType,
              onTap: () => _controller.selectType(type),
            ),
          ],
        ],
      ),
    );
  }
}

/// "New here? Create an account". Only the second part is tappable.
class _CreateAccountLink extends StatelessWidget {
  const _CreateAccountLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Wrap moves the link to a new line if it does not fit.
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 4.22,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.22),
          child: Text(
            'New here?',
            style: AppTextStyles.link.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        Semantics(
          button: true,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.22),
              child: Text(
                'Create an account',
                style: AppTextStyles.link.copyWith(color: AppColors.burgundy),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
