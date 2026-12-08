import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../models/report_form_models.dart';

/// Full-screen live camera for the web app (laptop webcam or phone camera).
/// Pops a [PickedEvidence] after a capture, [denied] if the browser camera
/// permission was refused, or null if the person closed it.
class WebCameraCaptureScreen extends StatefulWidget {
  const WebCameraCaptureScreen({super.key});

  static const String denied = 'camera-denied';

  @override
  State<WebCameraCaptureScreen> createState() => _WebCameraCaptureScreenState();
}

class _WebCameraCaptureScreenState extends State<WebCameraCaptureScreen> {
  List<CameraDescription> _cameras = const [];
  int _index = 0;
  static const Duration _wait = Duration(seconds: 30);

  CameraController? _controller;
  String? _error;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      _cameras = await availableCameras().timeout(_wait);
      if (_cameras.isEmpty) {
        _showError('No camera was found on this device.');
        return;
      }
      // Phones: start on the back camera. Laptops usually only have one.
      final int back = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      _index = back >= 0 ? back : 0;
      await _start();
    } on CameraException catch (e) {
      _fail(e);
    } catch (e) {
      _showError(_explain(e));
    }
  }

  Future<void> _start() async {
    final CameraController? old = _controller;
    if (mounted) setState(() => _controller = null);
    await old?.dispose();

    final CameraController next = CameraController(
      _cameras[_index],
      ResolutionPreset.high,
      enableAudio: false,
    );
    try {
      await next.initialize().timeout(_wait);
      if (!mounted) {
        await next.dispose();
        return;
      }
      setState(() => _controller = next);
    } on CameraException catch (e) {
      await next.dispose();
      _fail(e);
    } catch (e) {
      await next.dispose();
      _showError(_explain(e));
    }
  }

  /// Plain-words reason shown instead of an endless spinner.
  String _explain(Object e) {
    if (e is TimeoutException) {
      return 'The camera did not start. Check that no other app or tab is '
          'using it, that camera access is allowed for this site '
          '(lock icon in the address bar), then try again.';
    }
    return 'The camera could not be started.\n\n$e';
  }

  void _retry() {
    setState(() => _error = null);
    _init();
  }

  void _fail(CameraException e) {
    final String code = e.code.toLowerCase();
    if (code.contains('denied') || code.contains('permission')) {
      if (mounted) Navigator.of(context).pop(WebCameraCaptureScreen.denied);
      return;
    }
    _showError(e.description ?? 'The camera could not be started.');
  }

  void _showError(String message) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _switchCamera() async {
    _index = (_index + 1) % _cameras.length;
    await _start();
  }

  Future<void> _capture() async {
    final CameraController? c = _controller;
    if (c == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      final XFile shot = await c.takePicture();
      final bytes = await shot.readAsBytes();
      final bool png = (shot.mimeType ?? '').contains('png');
      final String name = 'photo_${DateTime.now().millisecondsSinceEpoch}.${png ? 'png' : 'jpg'}';
      if (mounted) Navigator.of(context).pop(PickedEvidence(name: name, bytes: bytes));
    } on CameraException catch (e) {
      _showError(e.description ?? 'The photo could not be taken.');
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final CameraController? c = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Take a photo'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: _retry,
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              )
            : c == null
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      Expanded(child: Center(child: CameraPreview(c))),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(width: 72),
                            GestureDetector(
                              onTap: _capture,
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _capturing ? Colors.grey : Colors.white,
                                  border: Border.all(color: Colors.white54, width: 4),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 72,
                              child: _cameras.length > 1
                                  ? IconButton(
                                      icon: const Icon(Icons.cameraswitch_outlined, color: Colors.white),
                                      tooltip: 'Switch camera',
                                      onPressed: _switchCamera,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
