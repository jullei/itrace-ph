import 'package:flutter/material.dart';

import '../../shared/widgets/app_button.dart';
import 'widgets/flow_widgets.dart';

/// "Camera access is off" / "Photos and files access is off".
/// Returns true when the user chose Open Settings.
Future<bool> showPermissionSheet(BuildContext context, {required bool camera}) async {
  final bool? open = await showFlowSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetMessage(
            icon: Icons.priority_high,
            title: camera ? 'Camera access is off' : 'Photos and files access is off',
            message: camera
                ? 'Turn on camera access in your phone settings to take a photo, or attach a saved file instead.'
                : 'Allow access in your phone settings to attach screenshots or PDFs. Your report details are kept.',
          ),
          SizedBox(
            width: double.infinity,
            child: AppButton(label: 'Open Settings', onPressed: () => Navigator.of(sheet).pop(true)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: AppButton.outlined(label: 'Not now', onPressed: () => Navigator.of(sheet).pop(false)),
          ),
        ],
      ),
    ),
  );
  return open == true;
}

/// "Submit this report?" Yes -> true, "Not yet, save as draft" -> false, dismissed -> null.
Future<bool?> showSubmitConfirmSheet(BuildContext context) {
  return showFlowSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetMessage(
            icon: Icons.send_outlined,
            title: 'Submit this report?',
            message:
                'Once submitted, authorized personnel will review it. You can track its status under My Reports.',
          ),
          SizedBox(
            width: double.infinity,
            child: AppButton(label: 'Yes, submit', onPressed: () => Navigator.of(sheet).pop(true)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: AppButton.outlined(label: 'Not yet, save as draft', onPressed: () => Navigator.of(sheet).pop(false)),
          ),
        ],
      ),
    ),
  );
}

/// "Delete this draft?" Delete -> true, Keep draft or dismissed -> false.
Future<bool> confirmDeleteDraft(BuildContext context) async {
  final bool? delete = await showFlowSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetMessage(
            icon: Icons.delete_outline,
            title: 'Delete this draft?',
            message: 'This draft will be permanently deleted.',
          ),
          SizedBox(
            width: double.infinity,
            child: AppButton(label: 'Delete draft', onPressed: () => Navigator.of(sheet).pop(true)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: AppButton.outlined(label: 'Keep draft', onPressed: () => Navigator.of(sheet).pop(false)),
          ),
        ],
      ),
    ),
  );
  return delete == true;
}

/// Back on the first step: keep what was typed? true = save as draft, false = discard, null = stay.
Future<bool?> confirmLeave(BuildContext context) {
  return showFlowSheet<bool>(
    context,
    Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetMessage(
            icon: Icons.edit_note,
            title: 'Leave this report?',
            message: 'Save it as a draft to finish later, or leave without saving.',
          ),
          SizedBox(
            width: double.infinity,
            child: AppButton(label: 'Save as draft', onPressed: () => Navigator.of(sheet).pop(true)),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: AppButton.outlined(label: 'Leave without saving', onPressed: () => Navigator.of(sheet).pop(false)),
          ),
        ],
      ),
    ),
  );
}

/// Where the evidence comes from: 'camera', 'gallery' or 'pdf' (null = dismissed).
Future<String?> showEvidenceSourceSheet(BuildContext context) {
  return showFlowSheet<String>(
    context,
    Builder(
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take a photo'),
            onTap: () => Navigator.of(sheet).pop('camera'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose a photo or screenshot'),
            onTap: () => Navigator.of(sheet).pop('gallery'),
          ),
          ListTile(
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: const Text('Choose a PDF'),
            onTap: () => Navigator.of(sheet).pop('pdf'),
          ),
        ],
      ),
    ),
  );
}
