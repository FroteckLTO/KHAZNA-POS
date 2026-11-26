import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerDialog extends StatefulWidget {
  final String title;
  const BarcodeScannerDialog({super.key, required this.title});

  static Future<String?> show(BuildContext context, String title) {
    return showDialog<String>(
      context: context,
      builder: (_) => BarcodeScannerDialog(title: title),
    );
  }

  @override
  State<BarcodeScannerDialog> createState() => _BarcodeScannerDialogState();
}

class _BarcodeScannerDialogState extends State<BarcodeScannerDialog> {
  final TextEditingController _manualCtrl = TextEditingController();
  bool _handled = false;

  @override
  void dispose() {
    _manualCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 210,
                child: MobileScanner(
                  onDetect: (capture) {
                    if (_handled) return;
                    final code = capture.barcodes.firstOrNull?.rawValue;
                    if (code != null && code.trim().isNotEmpty) {
                      _handled = true;
                      Navigator.of(context).pop(code.trim());
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manualCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Code-barres / QR',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final v = _manualCtrl.text.trim();
                    if (v.isNotEmpty) Navigator.of(context).pop(v);
                  },
                  child: const Text('OK'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
      ],
    );
  }
}
