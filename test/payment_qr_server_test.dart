import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_kita/services/payment_qr_server.dart';

void main() {
  test('PaymentQrServer memicu onPaid otomatis saat URL QR diakses', () async {
    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    final server = PaymentQrServer();
    var paidCount = 0;

    final url = await server.start(
      formattedTotal: 'Rp 24.000',
      totalItems: 2,
      onPaid: () => paidCount++,
    );
    addTearDown(server.stop);

    expect(url, isNotNull);
    final uri = Uri.parse(url!);
    final localUri = uri.replace(host: '127.0.0.1');

    final client = HttpClient();
    addTearDown(client.close);

    final request = await client.getUrl(localUri);
    final response = await request.close();
    final body = await utf8.decoder.bind(response).join();

    expect(response.statusCode, HttpStatus.ok);
    expect(body, contains('Pembayaran Berhasil!'));
    expect(paidCount, 1);

    // Akses ulang URL yang sama tidak boleh memicu onPaid dua kali
    final secondReq = await client.getUrl(localUri);
    final secondRes = await secondReq.close();
    await secondRes.drain<void>();
    expect(paidCount, 1);
  });
}
