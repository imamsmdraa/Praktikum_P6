import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/product_model.dart';

class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  // =========== FITUR PERBESAR QR (Dialog 1 Produk Saja) ===========
  void _showLargeQrDialog(
    BuildContext context,
    Product product,
    NumberFormat currency,
  ) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) {
        final screenSize = MediaQuery.sizeOf(dialogContext);
        final maxByWidth = screenSize.width * 0.6;
        final maxByHeight = screenSize.height * 0.42;
        final qrSize =
            (maxByWidth < maxByHeight ? maxByWidth : maxByHeight).clamp(
          200.0,
          320.0,
        );

        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    product.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${product.code}  •  ${currency.format(product.price)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black54,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Area putih lebar (quiet zone) agar kamera iPhone mudah fokus
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: QrImageView(
                      data: product.code,
                      size: qrSize,
                      version: QrVersions.auto,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Colors.black,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Arahkan kamera iPhone ke QR Code di atas',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close),
                      label: const Text('Tutup'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  // =========== FITUR PERBESAR QR END ===========

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Katalog Produk (Untuk Scan)')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: storeProducts.length,
            itemBuilder: (context, index) {
              final product = storeProducts[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      // =========== FITUR PERBESAR QR (Tap Thumbnail) ===========
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () =>
                            _showLargeQrDialog(context, product, currency),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: QrImageView(
                            data: product.code,
                            size: 100,
                            version: QrVersions.auto,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                      // =========== FITUR PERBESAR QR END ===========
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              product.code,
                              style: const TextStyle(color: Colors.grey),
                            ),
                            Text(
                              currency.format(product.price),
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            // =========== FITUR PERBESAR QR (Tombol Per Produk) ===========
                            const SizedBox(height: 8),
                            FilledButton.tonalIcon(
                              onPressed: () => _showLargeQrDialog(
                                context,
                                product,
                                currency,
                              ),
                              icon: const Icon(Icons.zoom_out_map, size: 18),
                              label: const Text('Perbesar QR'),
                            ),
                            // =========== FITUR PERBESAR QR END ===========
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
