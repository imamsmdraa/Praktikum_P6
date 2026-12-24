import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/remote_scanner_server.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  // =========== PENYESUAIAN LINUX & IPHONE (Deteksi Platform Scanner) ===========
  bool get _isMobileScannerSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  MobileScannerController? _controller;
  RemoteScannerServer? _remoteServer;
  final TextEditingController _manualCodeController = TextEditingController();
  String? _remoteUrl;
  String? _remoteError;
  // =========== PENYESUAIAN LINUX & IPHONE END ===========

  bool _handled = false;

  @override
  void initState() {
    super.initState();
    // =========== PENYESUAIAN LINUX & IPHONE (Inisialisasi Sesuai Platform) ===========
    if (_isMobileScannerSupported) {
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    } else {
      _startRemoteServer();
    }
    // =========== PENYESUAIAN LINUX & IPHONE END ===========
  }

  // =========== PENYESUAIAN LINUX & IPHONE (Server Remote iPhone untuk Linux) ===========
  Future<void> _startRemoteServer() async {
    final server = RemoteScannerServer();
    _remoteServer = server;
    try {
      final url = await server.start(_submitCode);
      if (!mounted) return;
      setState(() {
        _remoteUrl = url;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _remoteError = 'Gagal menyalakan server lokal: $e';
      });
    }
  }

  void _submitCode(String rawCode) {
    final value = rawCode.trim();
    if (_handled || value.isEmpty || !mounted) return;
    _handled = true;
    Navigator.pop(context, value);
  }
  // =========== PENYESUAIAN LINUX & IPHONE END ===========

  @override
  void dispose() {
    _controller?.dispose();
    _remoteServer?.stop();
    _manualCodeController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        _handled = true;
        Navigator.pop(context, value); // kirim hasil ke halaman sebelumnya
        return;
      }
    }
  }

  // =========== NILAI TAMBAHAN (Fungsi Toggle Senter Aman untuk iPhone/Web) ===========
  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.toggleTorch();
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Senter tidak tersedia di perangkat/browser ini.'),
        ),
      );
    }
  }
  // =========== NILAI TAMBAHAN END ===========

  // =========== PENYESUAIAN LINUX & IPHONE (Tampilan Fallback Linux) ===========
  Widget _buildLinuxScannerBody() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.phone_iphone, size: 40),
                      const SizedBox(height: 8),
                      const Text(
                        'Scan via iPhone (Mode Linux)',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Plugin mobile_scanner tidak mendukung kamera Linux secara langsung. '
                        'Scan QR di bawah pakai Kamera iPhone (Wi-Fi yang sama) untuk kirim hasil scan ke Linux:',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      if (_remoteUrl != null) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: QrImageView(
                            data: _remoteUrl!,
                            size: 200,
                            version: QrVersions.auto,
                            backgroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SelectableText(
                          _remoteUrl!,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ] else if (_remoteError != null) ...[
                        Text(
                          _remoteError!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ] else ...[
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Atau Input Kode Manual / USB Scanner',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _manualCodeController,
                        autofocus: true,
                        decoration: const InputDecoration(
                          labelText: 'Kode QR Produk',
                          hintText: 'Contoh: BRG-001',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: _submitCode,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () =>
                            _submitCode(_manualCodeController.text),
                        icon: const Icon(Icons.check),
                        label: const Text('Masukkan ke Keranjang'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  // =========== PENYESUAIAN LINUX & IPHONE END ===========

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Produk'),
        // =========== NILAI TAMBAHAN (Tombol Senter di AppBar) ===========
        actions: [
          if (controller != null)
            ValueListenableBuilder<MobileScannerState>(
              valueListenable: controller,
              builder: (context, state, _) {
                if (state.torchState == TorchState.unavailable) {
                  return const SizedBox.shrink();
                }
                final isOn = state.torchState == TorchState.on;
                return IconButton(
                  tooltip: isOn ? 'Matikan senter' : 'Nyalakan senter',
                  icon: Icon(isOn ? Icons.flash_on : Icons.flash_off),
                  onPressed: _toggleTorch,
                );
              },
            ),
        ],
        // =========== NILAI TAMBAHAN END ===========
      ),
      body: controller == null
          ? _buildLinuxScannerBody()
          // =========== PENYESUAIAN LINUX & IPHONE (MobileScanner iPhone/Web/Android) ===========
          : MobileScanner(
              controller: controller,
              tapToFocus: true,
              onDetect: _onDetect,
              overlayBuilder: (context, constraints) {
                final boxSize =
                    (constraints.biggest.shortestSide * 0.65).clamp(200.0, 300.0);
                return Center(
                  child: Container(
                    width: boxSize,
                    height: boxSize,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                );
              },
              errorBuilder: (context, error) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam_off,
                          size: 48,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Kamera tidak dapat diakses (${error.errorCode.name}).\n'
                          'Pastikan izin kamera aktif (di Safari iPhone, kamera live membutuhkan HTTPS).',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      // =========== PENYESUAIAN LINUX & IPHONE END ===========
    );
  }
}
