import 'dart:convert';
import 'dart:io';

// =========== PENYESUAIAN LINUX & IPHONE (Server LAN untuk Scan dari iPhone) ===========
class RemoteScannerServer {
  HttpServer? _server;
  bool _disposed = false;

  Future<String?> start(void Function(String code) onCodeReceived) async {
    await stop();
    _disposed = false;

    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, 8765);
    } on SocketException {
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    if (_disposed) {
      await server.close(force: true);
      return null;
    }
    _server = server;

    server.listen((request) async {
      if (request.method == 'POST' && request.uri.path == '/scan') {
        try {
          final body = await utf8.decoder.bind(request).join();
          final decoded = jsonDecode(body);
          final code = decoded is Map ? decoded['code']?.toString().trim() : '';

          if (code != null && code.isNotEmpty) {
            onCodeReceived(code);
            request.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..write(jsonEncode({'ok': true, 'code': code}));
          } else {
            request.response
              ..statusCode = HttpStatus.badRequest
              ..headers.contentType = ContentType.json
              ..write(jsonEncode({'ok': false, 'error': 'Kode kosong'}));
          }
        } on Object {
          request.response
            ..statusCode = HttpStatus.badRequest
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'ok': false, 'error': 'Payload tidak valid'}));
        }
        await request.response.close();
        return;
      }

      if (request.method == 'GET' && request.uri.path == '/scan') {
        final code = request.uri.queryParameters['code']?.trim();
        if (code != null && code.isNotEmpty) {
          onCodeReceived(code);
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.html
            ..write(_buildSuccessHtml(code));
          await request.response.close();
          return;
        }
      }

      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.html
        ..write(_scannerWebPageHtml);
      await request.response.close();
    });

    final ip = await _resolveLocalIp();
    return 'http://$ip:${server.port}';
  }

  Future<void> stop() async {
    _disposed = true;
    final server = _server;
    _server = null;
    if (server != null) {
      await server.close(force: true);
    }
  }

  Future<String> _resolveLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );

      String? fallbackIp;
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        final isVirtual = name.startsWith('docker') ||
            name.startsWith('br-') ||
            name.startsWith('veth') ||
            name.startsWith('virbr');
        for (final addr in iface.addresses) {
          if (addr.isLoopback) continue;
          if (!isVirtual) {
            return addr.address;
          }
          fallbackIp ??= addr.address;
        }
      }
      return fallbackIp ?? '127.0.0.1';
    } on Object {
      return '127.0.0.1';
    }
  }

  String _buildSuccessHtml(String code) {
    final safeCode = const HtmlEscape().convert(code);
    return '''
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>KasirKita - Terkirim</title>
  <style>
    body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; background: #f4f6f9; padding: 24px; text-align: center; }
    .card { background: #fff; max-width: 420px; margin: 40px auto; padding: 24px; border-radius: 16px; box-shadow: 0 4px 16px rgba(0,0,0,.08); }
    .ok { color: #16a34a; font-size: 20px; font-weight: 700; }
    a { display: inline-block; margin-top: 16px; padding: 12px 20px; background: #2563eb; color: #fff; text-decoration: none; border-radius: 10px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="ok">Kode Terkirim ke KasirKita!</div>
    <p>Kode: <strong>$safeCode</strong></p>
    <a href="/">Scan Lagi</a>
  </div>
</body>
</html>
''';
  }
}

const String _scannerWebPageHtml = '''
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">
  <title>KasirKita - Scanner iPhone</title>
  <style>
    * { box-sizing: border-box; }
    body { font-family: -apple-system, BlinkMacSystemFont, sans-serif; margin: 0; padding: 20px; background: #f3f4f6; color: #111827; }
    .card { max-width: 440px; margin: 0 auto; background: #fff; border-radius: 16px; padding: 20px; box-shadow: 0 4px 16px rgba(0,0,0,.08); }
    h1 { font-size: 20px; margin: 0 0 6px; }
    p { color: #4b5563; font-size: 14px; margin: 0 0 16px; line-height: 1.4; }
    .btn { display: block; width: 100%; padding: 14px; border: 0; border-radius: 12px; font-size: 16px; font-weight: 600; cursor: pointer; text-align: center; }
    .btn-primary { background: #2563eb; color: #fff; }
    .btn-secondary { background: #e5e7eb; color: #111827; margin-top: 10px; }
    input[type="text"] { width: 100%; padding: 12px; border: 1px solid #d1d5db; border-radius: 10px; font-size: 16px; margin-bottom: 10px; }
    .divider { text-align: center; color: #9ca3af; font-size: 12px; margin: 18px 0; }
    #status { margin-top: 14px; font-size: 14px; font-weight: 600; min-height: 20px; }
    .ok { color: #16a34a; }
    .err { color: #dc2626; }
    #fileInput { display: none; }
    canvas { display: none; }
  </style>
  <script src="https://cdn.jsdelivr.net/npm/jsqr@1.4.0/dist/jsQR.js"></script>
</head>
<body>
  <div class="card">
    <h1>KasirKita — Scanner iPhone</h1>
    <p>Foto QR produk dengan kamera iPhone atau ketik/tempel kodenya untuk mengirim langsung ke aplikasi Linux.</p>

    <label for="fileInput" class="btn btn-primary">Ambil Foto QR dengan Kamera iPhone</label>
    <input id="fileInput" type="file" accept="image/*" capture="environment">

    <div class="divider">atau kirim kode secara manual</div>

    <input id="codeInput" type="text" placeholder="Contoh: BRG-001" autocomplete="off">
    <button id="sendBtn" class="btn btn-secondary" type="button">Kirim Kode ke Kasir</button>

    <div id="status"></div>
    <canvas id="canvas"></canvas>
  </div>

  <script>
    const statusEl = document.getElementById('status');
    const codeInput = document.getElementById('codeInput');
    const sendBtn = document.getElementById('sendBtn');
    const fileInput = document.getElementById('fileInput');
    const canvas = document.getElementById('canvas');
    const ctx = canvas.getContext('2d', { willReadFrequently: true });

    function setStatus(msg, isError) {
      statusEl.textContent = msg;
      statusEl.className = isError ? 'err' : 'ok';
    }

    async function sendCode(code) {
      const cleaned = (code || '').trim();
      if (!cleaned) {
        setStatus('Masukkan kode produk terlebih dahulu.', true);
        return;
      }
      setStatus('Mengirim ' + cleaned + '...', false);
      try {
        const res = await fetch('/scan', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ code: cleaned })
        });
        const data = await res.json();
        if (res.ok && data.ok) {
          setStatus('Berhasil dikirim: ' + cleaned, false);
          codeInput.value = '';
        } else {
          setStatus(data.error || 'Gagal mengirim kode.', true);
        }
      } catch (e) {
        setStatus('Koneksi ke Linux terputus. Pastikan Wi-Fi sama.', true);
      }
    }

    sendBtn.addEventListener('click', () => sendCode(codeInput.value));
    codeInput.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') sendCode(codeInput.value);
    });

    fileInput.addEventListener('change', async (event) => {
      const file = event.target.files && event.target.files[0];
      if (!file) return;
      setStatus('Membaca QR dari foto...', false);

      try {
        const imgUrl = URL.createObjectURL(file);
        const img = new Image();
        img.onload = async () => {
          const maxDim = 1000;
          const scale = Math.min(1, maxDim / Math.max(img.width, img.height));
          canvas.width = Math.round(img.width * scale);
          canvas.height = Math.round(img.height * scale);
          ctx.drawImage(img, 0, 0, canvas.width, canvas.height);
          URL.revokeObjectURL(imgUrl);

          if ('BarcodeDetector' in window) {
            try {
              const detector = new BarcodeDetector({ formats: ['qr_code'] });
              const barcodes = await detector.detect(canvas);
              if (barcodes.length > 0 && barcodes[0].rawValue) {
                await sendCode(barcodes[0].rawValue);
                return;
              }
            } catch (_) {}
          }

          if (typeof jsQR === 'function') {
            const imgData = ctx.getImageData(0, 0, canvas.width, canvas.height);
            const result = jsQR(imgData.data, imgData.width, imgData.height);
            if (result && result.data) {
              await sendCode(result.data);
              return;
            }
          }

          setStatus('QR tidak terbaca dari foto. Coba dekatkan/perbesar QR atau ketik kode manual.', true);
        };
        img.onerror = () => setStatus('Gagal memuat foto.', true);
        img.src = imgUrl;
      } catch (err) {
        setStatus('Gagal memproses foto QR.', true);
      } finally {
        fileInput.value = '';
      }
    });
  </script>
</body>
</html>
''';
// =========== PENYESUAIAN LINUX & IPHONE END ===========
