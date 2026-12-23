import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:kasir_kita/main.dart';
import 'package:kasir_kita/models/product_model.dart';
import 'package:kasir_kita/pages/catalog_page.dart';
import 'package:kasir_kita/pages/pos_page.dart';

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

  testWidgets('CatalogPage menampilkan semua produk toko', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CatalogPage()));

    expect(find.text('Air Mineral 600ml'), findsOneWidget);
    expect(find.text('Roti Coklat'), findsOneWidget);
  });

  testWidgets('POSPage menonaktifkan tombol Bayar Sekarang saat keranjang kosong', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: POSPage()));

    expect(find.text('Keranjang kosong. Scan produk!'), findsOneWidget);
    final payButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Bayar Sekarang'),
    );
    expect(payButton.onPressed, isNull);
  });
}
