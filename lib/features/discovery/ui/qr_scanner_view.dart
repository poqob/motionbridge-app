import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:motion_bridge/l10n/app_localizations.dart';
import 'package:motion_bridge/utils/network_manager.dart';

class QrScannerView extends StatefulWidget {
  const QrScannerView({super.key});

  @override
  State<QrScannerView> createState() => _QrScannerViewState();
}

class _QrScannerViewState extends State<QrScannerView> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handled = false;
  bool _isConnecting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handled) return;
    final raw = capture.barcodes.isNotEmpty
        ? capture.barcodes.first.rawValue
        : null;
    if (raw == null || raw.trim().isEmpty) return;

    setState(() {
      _handled = true;
      _isConnecting = true;
    });

    final ok = await NetworkManager().connectFromQrPayload(raw);
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isConnecting = false;
      });
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.invalidQr)),
      );
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        _handled = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(loc.scanQr),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(
                  color: _isConnecting ? Colors.greenAccent : Colors.white70,
                  width: 2.5,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: _isConnecting
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.greenAccent),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
