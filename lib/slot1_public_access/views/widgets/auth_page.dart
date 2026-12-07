import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_motion.dart';
import '../../../shared/constants/app_spacing.dart';
import '../../../shared/constants/app_type.dart';
import '../../../shared/widgets/app_rail.dart';
import 'form_parts.dart';

abstract final class Slot1Breakpoints {
  static const double medium = 600;
  static const double minWideHeight = 480;
  static const double twoColumns = 700;

  static bool isWide(Size size) =>
      size.width >= medium && size.height >= minWideHeight;
}

/// Keeps content at most [AppSpacing.maxContentWidth] wide and centered, so
/// forms and cards do not stretch on tablets or in landscape.
class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = AppSpacing.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// The page frame of the Slot 1 screens.
///
/// An app bar with [title] and a back button when [onBack] is set. The
/// [children] start at the top and the [footer] sits at the bottom of the
/// screen; when they do not fit, the page scrolls and the footer follows
/// the content. With [centerContent] the children sit in the middle.
///
/// A [bottomBar] stays fixed at the bottom, above the keyboard when it is
/// open, for the main button of a long form. Tapping outside a field or
/// scrolling closes the keyboard.
///
/// A [fixed] page, such as Welcome, does not move when its content fits the
/// screen; it scrolls only when it would not fit (very large text,
/// landscape), so nothing is ever cut off.
///
/// On wider windows a [sideNavigation] (a rail) replaces the
/// [bottomNavigationBar], beside the page, as on every other role's pages.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    this.title,
    this.onBack,
    required this.children,
    this.footer = const [],
    this.centerContent = false,
    this.fixed = false,
    this.gap = AppSpacing.xl,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.page,
      AppSpacing.xs,
      AppSpacing.page,
      AppSpacing.xl,
    ),
    this.scrollController,
    this.bottomNavigationBar,
    this.sideNavigation,
    this.bottomBar,
    this.maxContentWidth = AppSpacing.maxContentWidth,
  });

  final String? title;
  final VoidCallback? onBack;
  final List<Widget> children;

  /// Buttons and links kept at the bottom of the screen when there is room.
  final List<Widget> footer;
  final bool centerContent;

  /// A page of choices that should stay still: no dragging or bouncing
  /// while everything fits on the screen.
  final bool fixed;

  /// Space between the children.
  final double gap;
  final EdgeInsets padding;
  final ScrollController? scrollController;
  final Widget? bottomNavigationBar;

  /// Used instead of [bottomNavigationBar] on wider windows.
  final Widget? sideNavigation;
  final Widget? bottomBar;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final bool hasBar = title != null || onBack != null;
    final Widget? docked = bottomBar;
    final bool useRail =
        sideNavigation != null && AppBreakpoints.isWide(context);
    final Widget? bottomNav = useRail ? null : bottomNavigationBar;

    final TargetPlatform platform = Theme.of(context).platform;
    final bool isPhone =
        platform == TargetPlatform.iOS || platform == TargetPlatform.android;

    final Widget page = SafeArea(
      bottom: bottomNav == null && docked == null,
      // Standard "fill the screen, scroll when longer" layout: the column is
      // at least as tall as the screen, and as tall as its content.
      child: LayoutBuilder(
        builder: (context, viewport) {
          final double topInset = !hasBar && padding.top == AppSpacing.xs
              ? viewport.maxHeight >= 720
                    ? AppSpacing.xxxl
                    : AppSpacing.lg
              : padding.top;
          final Widget scroll = SingleChildScrollView(
            controller: scrollController,
            // Pages can be dragged; on iPhone they bounce like native apps,
            // and tapping the status bar scrolls back to the top. A fixed
            // page moves only if its content is taller than the screen.
            physics: fixed
                ? const ClampingScrollPhysics()
                : const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ContentWidth(
              maxWidth: maxContentWidth,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: viewport.maxHeight),
                child: Padding(
                  padding: padding.copyWith(top: topInset),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (centerContent) const SizedBox.shrink(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: withGaps(children, gap),
                      ),
                      if (footer.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: gap),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: withGaps(footer, AppSpacing.sm),
                          ),
                        )
                      else if (centerContent)
                        const SizedBox.shrink(),
                    ],
                  ),
                ),
              ),
            ),
          );
          // A thin scroll bar while scrolling, as phones show it. Desktop
          // and web add their own.
          return isPhone
              ? Scrollbar(controller: scrollController, child: scroll)
              : scroll;
        },
      ),
    );

    return Scaffold(
      appBar: hasBar
          ? AppBar(
              automaticallyImplyLeading: false,
              leading: onBack == null
                  ? null
                  : IconButton(
                      onPressed: onBack,
                      tooltip: 'Back',
                      // An arrow on Android, a chevron on iPhone.
                      icon: const BackButtonIcon(),
                    ),
              title: title == null
                  ? null
                  : Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis),
            )
          : null,
      bottomNavigationBar: bottomNav,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: _withRail(
          docked == null
              ? page
              : Column(
                  children: [
                    Expanded(child: page),
                    _DockedBar(child: docked),
                  ],
                ),
          useRail,
        ),
      ),
    );
  }

  Widget _withRail(Widget body, bool useRail) =>
      useRail ? AppRailLayout(rail: sideNavigation!, body: body) : body;
}

/// The fixed bar at the bottom of a long form. Inside the page body, so it
/// rises with the keyboard.
class _DockedBar extends StatelessWidget {
  const _DockedBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.softGrey)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: ContentWidth(child: child),
        ),
      ),
    );
  }
}

/// Puts [gap] between [children].
///
/// An [AnimatedReveal] carries the gap after it inside itself, so a hidden
/// one leaves no empty space and a shown one slides the content below down.
List<Widget> withGaps(List<Widget> children, double gap) {
  return [
    for (final (index, child) in children.indexed) ...[
      if (child is AnimatedReveal)
        child.withGap(index == children.length - 1 ? 0 : gap)
      else ...[
        child,
        if (index < children.length - 1) SizedBox(height: gap),
      ],
    ],
  ];
}

/// Shows [child] with a fade while the space around it grows, and hides it
/// the same way when [child] becomes null.
///
/// Give [child] a key that changes with its content (for example the
/// message text) to cross-fade between two versions.
class AnimatedReveal extends StatefulWidget {
  const AnimatedReveal({super.key, required this.child, this.gap = 0});

  final Widget? child;

  /// Space kept below [child] while it is shown.
  final double gap;

  AnimatedReveal withGap(double value) =>
      AnimatedReveal(key: key, gap: value, child: child);

  @override
  State<AnimatedReveal> createState() => _AnimatedRevealState();
}

class _AnimatedRevealState extends State<AnimatedReveal> {
  final _Appearances _appearances = _Appearances();

  @override
  void didUpdateWidget(covariant AnimatedReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _appearances.update(_identity(oldWidget.child), _identity(widget.child));
  }

  static Object? _identity(Widget? child) =>
      child == null ? null : (child.key ?? const _Shown());

  @override
  Widget build(BuildContext context) {
    final Widget? shown = widget.child;
    return AnimatedSize(
      duration: AppMotion.medium,
      curve: AppMotion.curve,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: AppMotion.medium,
        switchInCurve: AppMotion.curve,
        switchOutCurve: AppMotion.curve,
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.passthrough,
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: KeyedSubtree(
          key: _appearances.key,
          child: shown == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: EdgeInsets.only(bottom: widget.gap),
                  child: shown,
                ),
        ),
      ),
    );
  }
}

/// Stands for a shown child without a key of its own.
class _Shown {
  const _Shown();
}

/// Gives each appearance of a fading child its own key.
///
/// AnimatedSwitcher keys its children. When the same message (or tab) comes
/// back while its earlier copy is still fading out, both would have the
/// same key, which Flutter refuses ("Duplicate keys found"). Counting the
/// changes keeps every copy distinct; an unchanged child keeps its key and
/// its state.
class _Appearances {
  int _count = 0;

  Key get key => ValueKey<int>(_count);

  void update(Object? before, Object? now) {
    if (before != now) _count++;
  }
}

/// Fades [child] in and lifts it slightly when it first appears.
class Entrance extends StatelessWidget {
  const Entrance({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;

  /// Wait before this element starts, to stagger several elements.
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final Duration total = AppMotion.slow + delay;
    final double start = delay.inMicroseconds / total.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: AppMotion.curve),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// A page heading, as "Welcome back" or "Too many attempts".
class AuthHeading extends StatelessWidget {
  const AuthHeading(this.text, {super.key, this.centered = false});

  final String text;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        textAlign: centered ? TextAlign.center : TextAlign.start,
        style: AppType.headline.copyWith(color: AppColors.textDark),
      ),
    );
  }
}

/// Grey text under a heading.
class AuthSubtitle extends StatelessWidget {
  const AuthSubtitle(this.text, {super.key, this.centered = false});

  final String text;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: centered ? TextAlign.center : TextAlign.start,
      style: AppType.body.copyWith(color: AppColors.textMuted),
    );
  }
}

/// A heading with a subtitle under it, kept close together.
class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.centered = false,
  });

  final String title;
  final String subtitle;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.stretch,
      children: [
        AuthHeading(title, centered: centered),
        const SizedBox(height: AppSpacing.xs),
        AuthSubtitle(subtitle, centered: centered),
      ],
    );
  }
}

/// A result screen: a round icon, a title and a message in the middle, and
/// the actions at the bottom (Figma 1.2.5, 1.2.6, 1.3.9, 1.4.7 and 1.5.12).
///
/// The content sits in the middle of the space above the actions on any
/// screen size, and enters with a short animation.
class StatusPage extends StatelessWidget {
  const StatusPage({
    super.key,
    required this.icon,
    this.iconColor = AppColors.deepBurgundy,
    this.iconBackground = AppColors.paleBlush,
    required this.title,
    required this.message,
    this.middle = const [],
    required this.actions,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;

  /// Shown under the message, such as the support email.
  final List<Widget> middle;

  /// Buttons and links at the bottom.
  final List<Widget> actions;

  static const Duration _step = Duration(milliseconds: 70);

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      centerContent: true,
      gap: AppSpacing.xxl,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      footer: actions,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Entrance(
              child: HeroIcon(
                icon: icon,
                color: iconColor,
                background: iconBackground,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Entrance(
              delay: _step,
              child: AuthHeader(
                title: title,
                subtitle: message,
                centered: true,
              ),
            ),
            for (final (index, item) in middle.indexed) ...[
              const SizedBox(height: AppSpacing.md),
              Entrance(delay: _step * (index + 2), child: item),
            ],
          ],
        ),
      ],
    );
  }
}

/// Cross-fades to a new [child] (with a short rise) when its key changes,
/// such as when a tab or filter changes. Children keep the full width.
class FadeSwitcher extends StatefulWidget {
  const FadeSwitcher({super.key, required this.child});

  final Widget child;

  @override
  State<FadeSwitcher> createState() => _FadeSwitcherState();
}

class _FadeSwitcherState extends State<FadeSwitcher> {
  final _Appearances _appearances = _Appearances();

  @override
  void didUpdateWidget(covariant FadeSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    _appearances.update(oldWidget.child.key, widget.child.key);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.medium,
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.passthrough,
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(key: _appearances.key, child: widget.child),
    );
  }
}

/// Fades between tab pages without shifting or resizing their contents. The
/// old tab fades out first and the new one fades in after it, so the two
/// tabs' text never shows on top of each other.
class TabPageSwitcher extends StatefulWidget {
  const TabPageSwitcher({super.key, required this.child});

  final Widget child;

  @override
  State<TabPageSwitcher> createState() => _TabPageSwitcherState();
}

class _TabPageSwitcherState extends State<TabPageSwitcher> {
  final _Appearances _appearances = _Appearances();

  @override
  void didUpdateWidget(covariant TabPageSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    _appearances.update(oldWidget.child.key, widget.child.key);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.medium,
        // The new tab starts once the old one is gone (the first third).
        switchInCurve: const Interval(0.35, 1, curve: AppMotion.curve),
        // The old tab runs backwards, from 1 to 0: it is gone at 0.65.
        switchOutCurve: const Interval(0.65, 1, curve: Curves.easeOut),
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.passthrough,
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: KeyedSubtree(key: _appearances.key, child: widget.child),
      ),
    );
  }
}

/// A section title with an optional "See all" link.
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppType.section.copyWith(color: AppColors.textDark),
            ),
          ),
        ),
        if (onSeeAll != null)
          Semantics(
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.sm),
              onTap: onSeeAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xxs,
                  vertical: AppSpacing.xxs,
                ),
                child: Text(
                  'See all',
                  style: AppType.bodyStrong.copyWith(color: AppColors.burgundy),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
