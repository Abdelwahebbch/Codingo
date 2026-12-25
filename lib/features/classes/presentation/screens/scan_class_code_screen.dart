import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pfe_test/core/presentation/widgets/app_widgets.dart';
import 'package:pfe_test/features/classes/domain/services/class_code.dart';

/// Scans the QR code of a class and closes with its code. Opening this screen
/// is what asks for the camera.
class ScanClassCodeScreen extends StatefulWidget {
  const ScanClassCodeScreen({super.key});

  @override
  State<ScanClassCodeScreen> createState() => _ScanClassCodeScreenState();
}

class _ScanClassCodeScreenState extends State<ScanClassCodeScreen> {
  final _camera =
      MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _isDone = false;
  bool _isOther = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isDone) return;
    for (final barcode in capture.barcodes) {
      final code = classCodeIn(barcode.rawValue ?? '');
      if (code == null) continue;
      _isDone = true;
      Navigator.pop(context, code);
      return;
    }
    if (!_isOther) setState(() => _isOther = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan the QR code')),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              controller: _camera,
              onDetect: _onDetect,
              errorBuilder: (context, error) => Center(
                child: EmptyState(
                  icon: Icons.no_photography_outlined,
                  title: 'The camera is not available',
                  message: error.errorCode ==
                          MobileScannerErrorCode.permissionDenied
                      ? 'Allow the camera for Codingo in the Android settings, '
                          'or go back and type the code.'
                      : 'Go back and type the code instead.',
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                  _isOther
                      ? 'This is not the QR code of a class.'
                      : 'Point the camera at the code your teacher shows.',
                  textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    );
  }
}
