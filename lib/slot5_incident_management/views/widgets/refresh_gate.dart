import 'package:flutter/material.dart';

import '../../../shared/utils/app_exception.dart';
import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../slot6_access_control_connection_detection/services/api_client.dart';
import '../../../slot6_access_control_connection_detection/views/access_denied_view.dart';
import '../../services/refreshable.dart';

/// Loads backend sources before showing a screen.
///
/// With Sample sources (not [Refreshable]) it shows the screen at once, in
/// the first frame. With backend sources it shows a spinner, then the screen,
/// or an error with "Try again". StatefulWidget: its loading and error
/// state changes while it is on screen.
class RefreshGate extends StatefulWidget {
  const RefreshGate({super.key, required this.sources, required this.builder});

  final List<Object> sources;
  final WidgetBuilder builder;

  @override
  State<RefreshGate> createState() => _RefreshGateState();
}

class _RefreshGateState extends State<RefreshGate> {
  late bool _isLoading = widget.sources.any((s) => s is Refreshable);
  String? _error;

  /// The server said this officer may not see it: show Access Denied.
  bool _isBlocked = false;

  @override
  void initState() {
    super.initState();
    if (_isLoading) _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _isBlocked = false;
    });
    String? error;
    bool isBlocked = false;
    try {
      for (final Object source in widget.sources) {
        await refreshSource(source);
      }
    } on AppException catch (e) {
      error = e.message;
      isBlocked =
          e is AccessBlockedException ||
          (e is Slot6ApiException && e.isAccessBlocked);
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _error = error;
      _isBlocked = isBlocked;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: SafeArea(child: LoadingView()));
    }
    if (_isBlocked) return const AccessDeniedView();
    final String? error = _error;
    if (error != null) {
      return Scaffold(
        body: SafeArea(
          child: ErrorView(message: error, onRetry: _load),
        ),
      );
    }
    return widget.builder(context);
  }
}
