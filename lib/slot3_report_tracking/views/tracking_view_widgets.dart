import 'package:flutter/material.dart';
import '../../shared/models/reporter_tab.dart';

const Color _ink = Color(0xFF17233A);
const Color _muted = Color(0xFF667085);
const Color _line = Color(0xFFE6EAF0);
const Color _brand = Color(0xFF176B5B);
const Color _surface = Color(0xFFF7F9FB);

class TrackingPage extends StatelessWidget {
  const TrackingPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.onBack,
    this.action,
    this.bottomNavigationBar,
  });
  final String title;
  final String? subtitle;
  final Widget child;
  final VoidCallback? onBack;
  final Widget? action;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    bottomNavigationBar: bottomNavigationBar,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onBack ?? () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back, color: _ink),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                subtitle!,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (action != null) action!,
                  ],
                ),
              ),
              const Divider(height: 1, color: _line),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

class TrackingBody extends StatelessWidget {
  const TrackingBody({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 28),
  });
  final List<Widget> children;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) =>
      ListView(padding: padding, children: children);
}

class TrackingCard extends StatelessWidget {
  const TrackingCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = Colors.white,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _line),
    ),
    child: child,
  );
}

class TrackingButton extends StatelessWidget {
  const TrackingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.enabled = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool enabled;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: outlined
        ? OutlinedButton(
            onPressed: enabled ? onPressed : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: _brand,
              side: const BorderSide(color: _brand),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(label),
          )
        : FilledButton(
            onPressed: enabled ? onPressed : null,
            style: FilledButton.styleFrom(
              backgroundColor: _brand,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(label),
          ),
  );
}

class TrackingStatePanel extends StatelessWidget {
  const TrackingStatePanel({
    super.key,
    required this.title,
    required this.message,
    this.buttonLabel,
    this.onPressed,
    this.icon = Icons.info_outline,
  });
  final String title, message;
  final String? buttonLabel;
  final VoidCallback? onPressed;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: _muted),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, height: 1.5),
          ),
          if (buttonLabel != null) ...[
            const SizedBox(height: 20),
            TrackingButton(label: buttonLabel!, onPressed: onPressed),
          ],
        ],
      ),
    ),
  );
}

class TrackingTag extends StatelessWidget {
  const TrackingTag(this.label, {super.key, this.color = _brand});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(.09),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class ReporterBottomNav extends StatelessWidget {
  const ReporterBottomNav({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final String selected;
  final ValueChanged<ReporterTab> onSelect;
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
