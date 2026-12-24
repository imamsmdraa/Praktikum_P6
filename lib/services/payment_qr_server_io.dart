import 'dart:convert';
import 'dart:io';
import 'dart:math';

// =========== SOAL 2 (Server LAN QR Pembayaran Otomatis via Scan iPhone) ===========
class PaymentQrServer {
  HttpServer? _server;
  String? _token;
  bool _paid = false;
  bool _disposed = false;

  Future<String?> start({
    required String formattedTotal,
    required int totalItems,
    required void Function() onPaid,
  }) async {
    await stop();

    _disposed = false;
    _paid = false;
    _token = _generateToken();

    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, 8766);
    } on SocketException {
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }
    if (_disposed) {
      await server.close(force: true);
      return null;
    }
    _server = server;

    server.listen((request) async {
      final isPayEndpoint =
          request.method == 'GET' && request.uri.path == '/pay';
      final reqToken = request.uri.queryParameters['token'];

      if (isPayEndpoint && reqToken != null && reqToken == _token) {
        if (!_paid) {
          _paid = true;
          onPaid();
        }
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.html
          ..write(_buildPaidHtml(formattedTotal, totalItems));
        await request.response.close();
        return;
      }

      request.response
        ..statusCode = HttpStatus.notFound
        ..headers.contentType = ContentType.text
        ..write('QR pembayaran tidak valid atau sudah kedaluwarsa.');
      await request.response.close();
    });

    final ip = await _resolveLocalIp();
    return 'http://$ip:${server.port}/pay?token=$_token';
  }

  Future<void> stop() async {
    _disposed = true;
    final server = _server;
    _server = null;
    _token = null;
    if (server != null) {
      await server.close(force: true);
    }
  }

  String _generateToken() {
    final random = Random();
    final number = random.nextInt(900000) + 100000;
    return '${DateTime.now().millisecondsSinceEpoch}-$number';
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

  String _buildPaidHtml(String formattedTotal, int totalItems) {
    final safeTotal = const HtmlEscape().convert(formattedTotal);
    return '''
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">
  <title>KasirKita - Pembayaran Berhasil</title>
  <style>
    * { box-sizing: border-box; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, sans-serif;
      margin: 0;
      padding: 24px;
      background: #f0fdf4;
      color: #14532d;
      display: flex;
      align-items: center;
      justify-content: center;
      min-height: 100vh;
    }
    .card {
      width: 100%;
      max-width: 400px;
      background: #ffffff;
      border-radius: 20px;
      padding: 28px 24px;
      text-align: center;
      box-shadow: 0 10px 30px rgba(22, 163, 74, 0.15);
    }
    .badge {
      width: 68px;
      height: 68px;
      margin: 0 auto 16px;
      border-radius: 50%;
      background: #16a34a;
      color: #ffffff;
      font-size: 36px;
      line-height: 68px;
      font-weight: bold;
    }
    h1 { font-size: 22px; margin: 0 0 8px; color: #166534; }
    .total { font-size: 28px; font-weight: 800; color: #111827; margin: 12px 0; }
    p { margin: 6px 0; color: #4b5563; font-size: 14px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">&#10003;</div>
    <h1>Pembayaran Berhasil!</h1>
    <div class="total">$safeTotal</div>
    <p>Total item: <strong>$totalItems</strong></p>
    <p>Transaksi di aplikasi KasirKita telah otomatis selesai dan keranjang dikosongkan.</p>
  </div>
</body>
</html>
''';
  }
}
// =========== SOAL 2 END ===========
