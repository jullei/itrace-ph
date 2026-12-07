import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import 'evidence_tile.dart';

/// A full-screen view of an evidence picture that can be zoomed in place, so
/// an officer can read small details without downloading the file.
///
/// Pinch, mouse wheel or trackpad zooms; drag moves; a double tap zooms in
/// and out. Close returns to the preview.
class EvidenceZoomView extends StatefulWidget {
  const EvidenceZoomView({super.key, required this.imageUrl, required this.name});

  /// The picture's address (a short-lived signed link).
  final String imageUrl;
  final String name;

  /// Opens the viewer over the current screen.
  static Future<void> show(
    BuildContext context, {
    required String imageUrl,
    required String name,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => EvidenceZoomView(imageUrl: imageUrl, name: name),
    ),
  );

  @override
  State<EvidenceZoomView> createState() => _EvidenceZoomViewState();
}

class _EvidenceZoomViewState extends State<EvidenceZoomView> {
  static const double _doubleTapScale = 3;

  final TransformationController _transform = TransformationController();
  Offset _doubleTapAt = Offset.zero;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  bool get _isZoomed => _transform.value.getMaxScaleOnAxis() > 1.01;

  /// Zooms in on the tapped point, or back out when already zoomed.
  void _toggleZoom() {
    if (_isZoomed) {
      _transform.value = Matrix4.identity();
      return;
    }
    final Offset p = _doubleTapAt;
    const double s = _doubleTapScale;
    // Scale by s about the tapped point (column-major matrix).
    _transform.value = Matrix4(
      s, 0, 0, 0, //
      0, s, 0, 0, //
      0, 0, 1, 0, //
      -p.dx * (s - 1), -p.dy * (s - 1), 0, 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: AppColors.pureWhite,
        title: Text(
          widget.name,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.small.copyWith(color: AppColors.pureWhite),
        ),
      ),
      body: SafeArea(
        child: GestureDetector(
          onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
          onDoubleTap: _toggleZoom,
          child: InteractiveViewer(
            transformationController: _transform,
            minScale: 1,
            maxScale: 8,
            child: Center(
              child: Image.network(
                widget.imageUrl,
                fit: BoxFit.contain,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const EvidenceTile(label: 'Loading file…', minHeight: 200),
                errorBuilder: (_, _, _) => const EvidenceTile(
                  label: "This file can't be opened.",
                  minHeight: 200,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
