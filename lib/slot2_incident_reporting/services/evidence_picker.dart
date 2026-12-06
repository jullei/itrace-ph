import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/report_form_models.dart';

/// Thrown when the phone's camera or photo/file permission is off.
class PickerPermissionDenied implements Exception {
  const PickerPermissionDenied({required this.camera});

  /// True for the camera, false for photos and files.
  final bool camera;
}

/// Chooses evidence on the phone. A class so tests can replace it.
abstract class EvidencePicker {
  Future<List<PickedEvidence>> takePhoto();
  Future<List<PickedEvidence>> choosePhotos();
  Future<List<PickedEvidence>> choosePdfs();
}

class DeviceEvidencePicker implements EvidencePicker {
  final ImagePicker _images = ImagePicker();

  @override
  Future<List<PickedEvidence>> takePhoto() async {
    try {
      final XFile? f = await _images.pickImage(source: ImageSource.camera);
      return f == null ? const [] : [await _read(f)];
    } on PlatformException catch (e) {
      throw _denied(e, camera: true);
    }
  }

  @override
  Future<List<PickedEvidence>> choosePhotos() async {
    try {
      final List<XFile> files = await _images.pickMultiImage();
      return [for (final XFile f in files) await _read(f)];
    } on PlatformException catch (e) {
      throw _denied(e, camera: false);
    }
  }

  @override
  Future<List<PickedEvidence>> choosePdfs() async {
    try {
      final FilePickerResult? r = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        allowMultiple: true,
        withData: true,
      );
      if (r == null) return const [];
      return [
        for (final PlatformFile f in r.files)
          if (f.bytes != null) PickedEvidence(name: f.name, bytes: f.bytes!),
      ];
    } on PlatformException catch (e) {
      throw _denied(e, camera: false);
    }
  }

  Future<PickedEvidence> _read(XFile f) async =>
      PickedEvidence(name: f.name, bytes: await f.readAsBytes());

  Object _denied(PlatformException e, {required bool camera}) {
    final String code = e.code.toLowerCase();
    return code.contains('denied') || code.contains('permission')
        ? PickerPermissionDenied(camera: camera)
        : e;
  }
}
