import 'package:flutter/material.dart';

import '../../shared/constants/app_colors.dart';
import '../../shared/constants/app_spacing.dart';
import '../../shared/constants/app_type.dart';
import '../../shared/models/reporter_tab.dart';
import '../../shared/widgets/app_button.dart';
import '../utils/tracking_breakpoints.dart';

// =============================================================================
// Page frame
// =============================================================================

/// How the title row is laid out.
///  * centered: back arrow, centered title (detail pages).
///  * leading:  back arrow, left-aligned title, optional action (Notifications).
///  * large:    big left-aligned title, no arrow (tab pages such as My Reports).
enum TrackingHeader { centered, leading, large }

class TrackingPage extends StatelessWidget {
  const TrackingPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.subtitleWidget,
    this.onBack,
    this.action,
    this.footer,
    this.navSelected,
    this.onNavSelect,
    this.header = TrackingHeader.centered,
    this.showBack = true,
    this.showHeader = true,
  });

  final String title;
  final String? subtitle;

  /// Replaces [subtitle], for example "ITP-2026-0118" plus a status pill.
  final Widget? subtitleWidget;
  final Widget child;
  final VoidCallback? onBack;
  final Widget? action;

  /// Pinned under the scrolling content.
  final Widget? footer;

  /// Set both to show the Home / My Reports / Guide / Profile navigation:
  /// a bottom bar on phones and a side rail from 600 px up.
  final ReporterTab? navSelected;
  final ValueChanged<ReporterTab>? onNavSelect;
  final TrackingHeader header;
  final bool showBack;
  final bool showHeader;

  bool get _hasNav => navSelected != null && onNavSelect != null;

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool rail = _hasNav && TrackingBreakpoints.useRail(width);
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: _hasNav && !rail
          ? ReporterBottomNav(selected: navSelected!, onSelect: onNavSelect!)
          : null,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rail) ...[
              ReporterSideRail(selected: navSelected!, onSelect: onNavSelect!),
              const VerticalDivider(width: 1, color: AppColors.softGrey),
            ],
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: TrackingBreakpoints.contentMax(
                        width,
                        AppSpacing.maxContentWidth,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showHeader) _header(context),
                        Expanded(child: child),
                        if (footer != null)
                          // A tall footer (four buttons) must never push the
                          // page into an overflow on a short screen.
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: box.maxHeight * 0.45,
                            ),
                            child: SingleChildScrollView(child: footer),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final bool centered = header == TrackingHeader.centered;
    final TextAlign align = centered ? TextAlign.center : TextAlign.start;
    final TextStyle titleStyle = header == TrackingHeader.large
        ? AppType.headline.copyWith(color: AppColors.textDark)
        : AppType.bodyStrong.copyWith(
            fontSize: 17,
            height: 22 / 17,
            color: AppColors.textDark,
          );

    final Widget text = Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          Text(
            title,
            textAlign: align,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          ),
        if (subtitleWidget != null)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: subtitleWidget!,
          )
        else if (subtitle != null && subtitle!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              subtitle!,
              textAlign: align,
              style: AppType.small.copyWith(color: AppColors.textMuted),
            ),
          ),
      ],
    );

    final Widget back = IconButton(
      tooltip: 'Back',
      onPressed: onBack ?? () => Navigator.maybePop(context),
      icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
    );

    switch (header) {
      case TrackingHeader.large:
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Row(
            children: [
              Expanded(child: text),
              ?action,
            ],
          ),
        );
      case TrackingHeader.leading:
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          child: Row(
            children: [
              back,
              Expanded(child: text),
              ?action,
            ],
          ),
        );
      case TrackingHeader.centered:
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Row(
            children: [
              showBack ? back : const SizedBox(width: 48, height: 48),
              Expanded(child: text),
              action ?? const SizedBox(width: 48, height: 48),
            ],
          ),
        );
    }
  }
}

/// Lays [children] out in one column on phones and in two columns from
/// 700 px up. Cards keep their own height (no stretching).
class TrackingResponsiveColumns extends StatelessWidget {
  const TrackingResponsiveColumns({
    super.key,
    required this.children,
    this.spacing = 12,
    this.minColumnWidth = 300,
  });
  final List<Widget> children;
  final double spacing;
  final double minColumnWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final bool two =
          TrackingBreakpoints.twoColumns(MediaQuery.sizeOf(context).width) &&
          box.maxWidth >= minColumnWidth * 2 + spacing;
      if (!two) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(height: spacing),
              children[i],
            ],
          ],
        );
      }
      final double w = (box.maxWidth - spacing) / 2;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [for (final Widget c in children) SizedBox(width: w, child: c)],
      );
    },
  );
}

class TrackingBody extends StatelessWidget {
  const TrackingBody({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
    this.controller,
  });
  final List<Widget> children;
  final EdgeInsets padding;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) =>
      ListView(controller: controller, padding: padding, children: children);
}

/// Buttons pinned at the bottom of a page.
class TrackingFooter extends StatelessWidget {
  const TrackingFooter({super.key, required this.children, this.note});
  final List<Widget> children;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final bool wide =
        TrackingBreakpoints.twoColumns(MediaQuery.sizeOf(context).width) &&
        children.length > 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                note!,
                textAlign: TextAlign.center,
                style: AppType.caption.copyWith(color: AppColors.textMuted),
              ),
            ),
          if (wide)
            Row(
              children: [
                for (int i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: children[i]),
                ],
              ],
            )
          else
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              children[i],
            ],
        ],
      ),
    );
  }
}

// =============================================================================
// Cards, banners, tags, buttons
// =============================================================================

class TrackingCard extends StatelessWidget {
  const TrackingCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.pureWhite,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: borderColor ?? AppColors.softGrey),
    ),
    child: child,
  );
}

/// A card that can be tapped, such as a report or a notification.
class TrackingTapCard extends StatelessWidget {
  const TrackingTapCard({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(14),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.softGrey),
    );
    return Material(
      color: AppColors.pureWhite,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

enum TrackingTone { alert, notice, success }

/// Pink (alert), cream (notice) or green (success) message box.
class TrackingBanner extends StatelessWidget {
  const TrackingBanner({
    super.key,
    this.message,
    this.child,
    this.tone = TrackingTone.alert,
    this.onRetry,
    this.onDismiss,
  }) : assert(message != null || child != null);

  final String? message;
  final Widget? child;
  final TrackingTone tone;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, Color? border) = switch (tone) {
      TrackingTone.alert => (AppColors.paleBlush, AppColors.deepBurgundy, null),
      TrackingTone.notice => (AppColors.cream, AppColors.textDark, null),
      TrackingTone.success => (
        AppColors.successTint,
        AppColors.successGreen,
        AppColors.successGreen,
      ),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                child ??
                    Text(message!, style: AppType.small.copyWith(color: fg)),
                if (onRetry != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: FilledButton(
                      onPressed: onRetry,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Retry'),
                    ),
                  ),
              ],
            ),
          ),
          if (onDismiss != null)
            InkResponse(
              onTap: onDismiss,
              child: Icon(Icons.close, size: 18, color: fg),
            ),
        ],
      ),
    );
  }
}

class TrackingTag extends StatelessWidget {
  const TrackingTag(
    this.label, {
    super.key,
    this.background = AppColors.paleBlush,
    this.foreground = AppColors.deepBurgundy,
  });
  final String label;
  final Color background, foreground;

  const TrackingTag.success(this.label, {super.key})
    : background = AppColors.successTint,
      foreground = AppColors.successGreen;

  const TrackingTag.neutral(this.label, {super.key})
    : background = AppColors.softGrey,
      foreground = AppColors.textMuted;

  const TrackingTag.warning(this.label, {super.key})
    : background = AppColors.cream,
      foreground = AppColors.warningText;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: ShapeDecoration(color: background, shape: const StadiumBorder()),
    child: Text(
      label,
      style: AppType.captionStrong.copyWith(color: foreground),
    ),
  );
}

class TrackingButton extends StatelessWidget {
  const TrackingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.enabled = true,
    this.isLoading = false,
    this.destructive = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool enabled;
  final bool isLoading;

  /// Dark burgundy fill for Withdraw, Discard and Delete.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? action = enabled ? onPressed : null;
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? AppButton.outlined(
              label: label,
              onPressed: action,
              isLoading: isLoading,
            )
          : AppButton(
              label: label,
              onPressed: action,
              isLoading: isLoading,
              backgroundColor: destructive && enabled
                  ? AppColors.deepBurgundy
                  : null,
            ),
    );
  }
}

class TrackingFilterChip extends StatelessWidget {
  const TrackingFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final StadiumBorder shape = StadiumBorder(
      side: BorderSide(
        color: selected ? AppColors.burgundy : AppColors.softGrey,
        width: selected ? 1.5 : 1,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? AppColors.paleBlush : AppColors.pureWhite,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Text(
              label,
              style: AppType.small.copyWith(
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.deepBurgundy : AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// States
// =============================================================================

/// Centered message with an optional pink icon circle and button.
class TrackingStatePanel extends StatelessWidget {
  const TrackingStatePanel({
    super.key,
    this.title,
    required this.message,
    this.buttonLabel,
    this.onPressed,
    this.icon,
    this.boxed = false,
    this.buttonOutlined = false,
  });

  /// "Session expired": clock icon in a white card, Log in again.
  const TrackingStatePanel.sessionExpired({
    super.key,
    required VoidCallback onLogIn,
  }) : title = 'Session expired',
       message = 'Your session has expired. Please log in again.',
       buttonLabel = 'Log in again',
       onPressed = onLogIn,
       icon = Icons.schedule_rounded,
       boxed = true,
       buttonOutlined = false;

  /// "Access Blocked": lock icon, Back to My Reports.
  const TrackingStatePanel.accessBlocked({
    super.key,
    required VoidCallback onBack,
  }) : title = 'Access Blocked',
       message = 'This report does not belong to your account, so it cannot be shown.',
       buttonLabel = 'Back to My Reports',
       onPressed = onBack,
       icon = Icons.lock_outline_rounded,
       boxed = false,
       buttonOutlined = false;

  /// "Unable to load ... Check your connection and try again." with Retry.
  const TrackingStatePanel.loadError({
    super.key,
    required this.message,
    required VoidCallback onRetry,
    bool withIcon = false,
  }) : title = null,
       buttonLabel = 'Retry',
       onPressed = onRetry,
       icon = withIcon ? Icons.description_outlined : null,
       boxed = false,
       buttonOutlined = false;

  final String? title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool boxed;
  final bool buttonOutlined;

  @override
  Widget build(BuildContext context) {
    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              color: AppColors.paleBlush,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: AppColors.burgundy),
          ),
          const SizedBox(height: 20),
        ],
        if (title != null) ...[
          Text(
            title!,
            textAlign: TextAlign.center,
            style: AppType.bodyStrong.copyWith(
              fontSize: 18,
              height: 24 / 18,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppType.small.copyWith(
            color: AppColors.textMuted,
            height: 1.5,
          ),
        ),
        if (buttonLabel != null) ...[
          const SizedBox(height: 24),
          TrackingButton(
            label: buttonLabel!,
            onPressed: onPressed,
            outlined: buttonOutlined,
          ),
        ],
      ],
    );
    if (boxed) {
      content = TrackingCard(padding: const EdgeInsets.all(24), child: content);
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: content,
      ),
    );
  }
}

/// Grey placeholder block for loading states.
class TrackingSkeleton extends StatelessWidget {
  const TrackingSkeleton({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });
  final double? width;
  final double height, radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFD9D5D4),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// A white card full of grey bars.
class TrackingSkeletonCard extends StatelessWidget {
  const TrackingSkeletonCard({super.key, this.lines = 3});
  final int lines;

  @override
  Widget build(BuildContext context) => TrackingCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            TrackingSkeleton(width: 96, height: 22, radius: 11),
            SizedBox(width: 8),
            TrackingSkeleton(width: 64, height: 22, radius: 11),
          ],
        ),
        for (int i = 0; i < lines - 1; i++) ...[
          const SizedBox(height: 10),
          TrackingSkeleton(height: 16, width: i == 0 ? double.infinity : 220),
        ],
      ],
    ),
  );
}

// =============================================================================
// Bottom sheets
// =============================================================================

/// A dimmed overlay with a sheet at the bottom. Put it in a [Stack] above the
/// page, for sheets whose state lives in a controller (Withdraw, Discard).
class TrackingSheetOverlay extends StatelessWidget {
  const TrackingSheetOverlay({
    super.key,
    required this.visible,
    required this.onDismiss,
    required this.child,
  });
  final bool visible;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onDismiss,
              child: const ColoredBox(color: Color(0x73000000)),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.maxContentWidth,
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// The white rounded sheet itself: title, optional message, then buttons.
class TrackingSheetBody extends StatelessWidget {
  const TrackingSheetBody({
    super.key,
    required this.title,
    this.message,
    required this.children,
  });
  final String title;
  final String? message;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.pureWhite,
    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: AppType.bodyStrong.copyWith(
                fontSize: 20,
                height: 26 / 20,
                color: AppColors.textDark,
              ),
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  message!,
                  style: AppType.small.copyWith(color: AppColors.textMuted),
                ),
              ),
            const SizedBox(height: 16),
            for (int i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

/// Opens a [TrackingSheetBody] with the system modal sheet.
Future<T?> showTrackingSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: builder,
    );

// =============================================================================
// Dashed upload tile
// =============================================================================

class TrackingDashedTile extends StatelessWidget {
  const TrackingDashedTile({
    super.key,
    required this.label,
    required this.onTap,
  });
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Add $label file',
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: CustomPaint(
        painter: _DashedRRectPainter(color: AppColors.stoneGrey, radius: 12),
        child: Container(
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: AppType.small.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ),
    ),
  );
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 3), paint);
        distance += 6;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}

// =============================================================================
// Bottom navigation (Home, My Reports, Guide, Profile)
// =============================================================================

class ReporterBottomNav extends StatelessWidget {
  const ReporterBottomNav({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final ReporterTab selected;
  final ValueChanged<ReporterTab> onSelect;

  static const List<(IconData, IconData)> _icons = [
    (Icons.home_outlined, Icons.home_rounded),
    (Icons.format_list_bulleted_rounded, Icons.format_list_bulleted_rounded),
    (Icons.menu_book_outlined, Icons.menu_book_rounded),
    (Icons.person_outline_rounded, Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AppColors.softGrey)),
    ),
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.pureWhite,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          height: 68,
          indicatorColor: AppColors.paleBlush,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              size: 22,
              color: states.contains(WidgetState.selected)
                  ? AppColors.burgundy
                  : AppColors.textMuted,
            ),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppType.nav.copyWith(
                    color: AppColors.burgundy,
                    fontWeight: FontWeight.w600,
                  )
                : AppType.nav.copyWith(color: AppColors.textMuted),
          ),
        ),
        child: NavigationBar(
          selectedIndex: selected.index,
          onDestinationSelected: (i) => onSelect(ReporterTab.values[i]),
          destinations: [
            for (final ReporterTab tab in ReporterTab.values)
              NavigationDestination(
                icon: Icon(_icons[tab.index].$1),
                selectedIcon: Icon(_icons[tab.index].$2),
                label: tab.label,
              ),
          ],
        ),
      ),
    ),
  );
}

/// Side rail used instead of [ReporterBottomNav] from 600 px up.
class ReporterSideRail extends StatelessWidget {
  const ReporterSideRail({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final ReporterTab selected;
  final ValueChanged<ReporterTab> onSelect;

  @override
  Widget build(BuildContext context) => NavigationRailTheme(
    data: NavigationRailThemeData(
      backgroundColor: AppColors.pureWhite,
      indicatorColor: AppColors.paleBlush,
      selectedIconTheme: const IconThemeData(
        size: 22,
        color: AppColors.burgundy,
      ),
      unselectedIconTheme: const IconThemeData(
        size: 22,
        color: AppColors.textMuted,
      ),
      selectedLabelTextStyle: AppType.nav.copyWith(
        color: AppColors.burgundy,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelTextStyle: AppType.nav.copyWith(
        color: AppColors.textMuted,
      ),
    ),
    child: NavigationRail(
      selectedIndex: selected.index,
      onDestinationSelected: (i) => onSelect(ReporterTab.values[i]),
      labelType: NavigationRailLabelType.all,
      destinations: [
        for (final ReporterTab tab in ReporterTab.values)
          NavigationRailDestination(
            icon: Icon(ReporterBottomNav._icons[tab.index].$1),
            selectedIcon: Icon(ReporterBottomNav._icons[tab.index].$2),
            label: Text(tab.label),
          ),
      ],
    ),
  );
}
