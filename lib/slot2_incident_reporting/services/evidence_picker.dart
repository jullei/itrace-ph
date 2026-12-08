
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_navigator.dart';
import '../models/report_form_models.dart';
import '../views/web_camera_capture_screen.dart';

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
    // Browsers (laptop or phone): open the live camera inside the app.
    // image_picker's web camera is only a hint that desktop ignores.
    if (kIsWeb) return _takePhotoOnWeb();
    try {
      final XFile? f = await _images.pickImage(source: ImageSource.camera);
      return f == null ? const [] : [await _read(f)];
    } on PlatformException catch (e) {
      throw _denied(e, camera: true);
    }
  }

  Future<List<PickedEvidence>> _takePhotoOnWeb() async {
    final NavigatorState? nav = appNavigatorKey.currentState;
    if (nav == null) return const [];
    final Object? result = await nav.push<Object>(
      MaterialPageRoute<Object>(
        fullscreenDialog: true,
        builder: (_) => const WebCameraCaptureScreen(),
      ),
    );
    if (result is PickedEvidence) return [result];
    if (result == WebCameraCaptureScreen.denied) {
      throw const PickerPermissionDenied(camera: true);
    }
    return const [];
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
      final List<PlatformFile> files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );

      if (files.isEmpty) return const [];

      return [
        for (final PlatformFile f in files)
          PickedEvidence(
            name: f.name,
            bytes: await f.readAsBytes(),
          ),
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
