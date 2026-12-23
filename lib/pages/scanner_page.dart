import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;

  // =========== NILAI TAMBAHAN (State Tombol Senter) ===========
  bool _torchEnabled = false;
  // =========== NILAI TAMBAHAN END ===========

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null) {
        _handled = true;
        Navigator.pop(context, value); // kirim hasil ke halaman sebelumnya
        return;
      }
    }
  }

  // =========== NILAI TAMBAHAN (Fungsi Toggle Senter) ===========
  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    if (!mounted) return;
    setState(() {
      _torchEnabled = !_torchEnabled;
    });
  }
  // =========== NILAI TAMBAHAN END ===========

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Produk'),
        // =========== NILAI TAMBAHAN (Tombol Senter di AppBar) ===========
        actions: [
          IconButton(
            tooltip: _torchEnabled ? 'Matikan senter' : 'Nyalakan senter',
            icon: Icon(
              _torchEnabled ? Icons.flash_on : Icons.flash_off,
            ),
            onPressed: _toggleTorch,
          ),
        ],
        // =========== NILAI TAMBAHAN END ===========
      ),
      body: MobileScanner(
        controller: _controller,
        onDetect: _onDetect,
      ),
    );
  }
}
