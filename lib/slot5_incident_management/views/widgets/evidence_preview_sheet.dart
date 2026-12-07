import 'package:flutter/material.dart';

import '../../../shared/constants/app_colors.dart';
import '../../../shared/constants/app_text_styles.dart';
import '../../../shared/widgets/demo_note.dart';
import '../../../slot4_dashboards_reporting_guide_settings/services/link_opener.dart';
import '../../models/evidence_file.dart';
import '../../services/evidence_link_source.dart';
import 'action_button.dart';
import 'evidence_row.dart';
import 'evidence_tile.dart';
import 'evidence_zoom_view.dart';
import 'personnel_sheet.dart';

/// Figma "Modal · Evidence preview".
///
/// A file with a storage key (live mode) shows the real picture and can be
/// downloaded. A sample file shows Figma's placeholder.
/// Opening it is NOT LOGGED. See EvidenceReviewController.
class EvidencePreviewSheet extends StatefulWidget {
  const EvidencePreviewSheet({super.key, required this.file});

  final EvidenceFile file;

  /// Opens the sheet. Completes when it closes.
  static Future<void> show(BuildContext context, EvidenceFile file) =>
      PersonnelSheet.show<void>(context, EvidencePreviewSheet(file: file));

  @override
  State<EvidencePreviewSheet> createState() => _EvidencePreviewSheetState();
}

class _EvidencePreviewSheetState extends State<EvidencePreviewSheet> {
  Future<Uri?>? _link;
  String? _message;

  bool get _isReal => widget.file.storageKey != null;

  @override
  void initState() {
    super.initState();
    if (_isReal) _link = evidenceLinkSource.link(widget.file);
  }

  Future<void> _download(Uri link) async {
    final bool opened = await linkOpener(link);
    if (!opened && mounted) {
      setState(() => _message = "This file can't be opened.");
    }
  }

  Widget _preview(AsyncSnapshot<Uri?> snap) {
    if (snap.connectionState != ConnectionState.done) {
      return const EvidenceTile(label: 'Loading file…', minHeight: 200);
    }
    final Uri? link = snap.data;
    if (snap.hasError || link == null) {
      return const EvidenceTile(label: "This file can't be opened.", minHeight: 200);
    }
    if (!widget.file.isImage) {
      return EvidenceTile(label: '${widget.file.type} file', minHeight: 200);
    }
    // Tap the picture to open it full screen and zoom, with no download.
    return Semantics(
      button: true,
      label: 'Zoom ${widget.file.name}',
      child: GestureDetector(
        onTap: () => EvidenceZoomView.show(
          context,
          imageUrl: link.toString(),
          name: widget.file.name,
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                link.toString(),
                fit: BoxFit.contain,
                height: 320,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const EvidenceTile(label: 'Loading file…', minHeight: 200),
                errorBuilder: (_, _, _) => const EvidenceTile(
                  label: "This file can't be opened.",
                  minHeight: 200,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap the photo to zoom',
              style: AppTextStyles.meta.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget title = Text(
      fileNameWithBreaks(widget.file.name),
      style: AppTextStyles.detailTitle.copyWith(color: AppColors.textDark),
    );
    if (!_isReal) {
      return PersonnelSheet(
        children: [
          title,
          const SizedBox(height: 20),
          const EvidenceTile(label: 'Evidence preview', minHeight: 200),
          const SizedBox(height: 10),
          const ActionButton(label: 'Download', onTap: null),
          const SizedBox(height: 8),
          const DemoNote(message: 'Demo only. Files cannot be downloaded.'),
          const SizedBox(height: 8),
          ActionButton(label: 'Cancel', onTap: () => Navigator.of(context).pop()),
        ],
      );
    }
    return FutureBuilder<Uri?>(
      future: _link,
      builder: (context, snap) {
        final Uri? link = snap.hasError ? null : snap.data;
        return PersonnelSheet(
          children: [
            title,
            const SizedBox(height: 20),
            _preview(snap),
            const SizedBox(height: 10),
            ActionButton(
              label: 'Download',
              onTap: link == null ? null : () => _download(link),
            ),
            if (_message != null) ...[
              const SizedBox(height: 8),
              Text(_message!, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 8),
            ActionButton(label: 'Cancel', onTap: () => Navigator.of(context).pop()),
          ],
        );
      },
    );
  }
}
