import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:kasir_kita/main.dart';
import 'package:kasir_kita/models/product_model.dart';
import 'package:kasir_kita/pages/catalog_page.dart';
import 'package:kasir_kita/pages/pos_page.dart';
import 'package:kasir_kita/pages/scanner_page.dart';

void main() {
  test('CartItem menghitung subtotal berdasarkan quantity', () {
    final item = CartItem(product: storeProducts[1], quantity: 2);
    expect(item.subtotal, 24000);
  });

  testWidgets('MainMenu menampilkan tombol navigasi KasirKita', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Sistem Kasir'), findsOneWidget);
    expect(find.text('Masuk ke Mesin Kasir'), findsOneWidget);
    expect(find.text('Lihat Katalog (Sumber QR)'), findsOneWidget);
  });

  testWidgets(
    'CatalogPage menampilkan produk dan tombol Perbesar QR menampilkan 1 QR besar',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CatalogPage()));

      expect(find.text('Air Mineral 600ml'), findsOneWidget);
      expect(find.text('Roti Coklat'), findsOneWidget);
      expect(find.text('Perbesar QR'), findsWidgets);

      await tester.tap(find.text('Perbesar QR').first);
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(
        find.text('Arahkan kamera iPhone ke QR Code di atas'),
        findsOneWidget,
      );
      expect(find.text('Tutup'), findsOneWidget);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    },
  );

  testWidgets(
    'POSPage menonaktifkan tombol Bayar Sekarang saat keranjang kosong',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: POSPage()));

      expect(find.text('Keranjang kosong. Scan produk!'), findsOneWidget);
      final payButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Bayar Sekarang'),
      );
      expect(payButton.onPressed, isNull);
    },
  );

  testWidgets(
    'ScannerPage di Linux menampilkan mode fallback dan mengirim kode manual',
    (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        String? scannedCode;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      scannedCode = await Navigator.push<String>(
                        context,
                        MaterialPageRoute(builder: (_) => const ScannerPage()),
                      );
                    },
                    child: const Text('Buka Scanner'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Scanner'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Scan via handphone'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'BRG-002');
        await tester.ensureVisible(find.text('Masukkan ke Keranjang'));
        await tester.tap(find.text('Masukkan ke Keranjang'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(scannedCode, 'BRG-002');
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets(
    'POSPage menampilkan QR pembayaran saat Bayar Sekarang ditekan dan mengosongkan keranjang saat selesai',
    (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      try {
        await tester.pumpWidget(const MaterialApp(home: POSPage()));

        // Tambah produk BRG-002 melalui ScannerPage mode Linux
        await tester.tap(find.text('Scan Produk'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        await tester.enterText(find.byType(TextField), 'BRG-002');
        await tester.ensureVisible(find.text('Masukkan ke Keranjang'));
        await tester.tap(find.text('Masukkan ke Keranjang'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('1x Roti Coklat'), findsOneWidget);

        // Tambah kuantitas langsung lewat tombol +
        await tester.tap(find.byIcon(Icons.add_circle_outline));
        await tester.pump();
        expect(find.text('2x Roti Coklat'), findsOneWidget);

        // Kurangi kuantitas langsung lewat tombol -
        await tester.tap(find.byIcon(Icons.remove_circle_outline));
        await tester.pump();
        expect(find.text('1x Roti Coklat'), findsOneWidget);

        // Tekan Bayar Sekarang dan pastikan dialog QR muncul
        await tester.tap(find.text('Bayar Sekarang'));
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();

        expect(find.text('Konfirmasi Pembayaran'), findsOneWidget);
        expect(find.byType(QrImageView), findsOneWidget);

        // Selesaikan transaksi
        await tester.tap(find.text('Ya'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('Keranjang kosong. Scan produk!'), findsOneWidget);
        expect(find.text('Transaksi Berhasil!'), findsOneWidget);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}
