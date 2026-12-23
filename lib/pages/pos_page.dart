import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/product_model.dart';
import 'scanner_page.dart';

class POSPage extends StatefulWidget {
  const POSPage({super.key});

  @override
  State<POSPage> createState() => _POSPageState();
}

class _POSPageState extends State<POSPage> {
  // =========== SOAL 1 (Keranjang Menggunakan CartItem & Hitung Total Qty) ===========
  final List<CartItem> cart = [];

  final currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  double get totalTransaction =>
      cart.fold(0, (sum, item) => sum + item.subtotal);
  // =========== SOAL 1 END ===========

  Future<void> _openScanner() async {
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const ScannerPage()),
    );
    if (code != null && mounted) {
      _processCode(code);
    }
  }

  void _processCode(String code) {
    final product = storeProducts.where((p) => p.code == code).firstOrNull;
    if (product == null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Produk Tidak Dikenal'),
          content: Text("Kode barang '$code' tidak ada di database."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    // =========== SOAL 1 (Tambah Qty Jika Produk Sudah Ada di Keranjang) ===========
    setState(() {
      final existingIndex =
          cart.indexWhere((item) => item.product.code == product.code);
      if (existingIndex != -1) {
        cart[existingIndex].quantity++;
      } else {
        cart.add(CartItem(product: product));
      }
    });
    // =========== SOAL 1 END ===========

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Berhasil menambah: ${product.name}')),
    );
  }

  // =========== SOAL 2 (Dialog Konfirmasi Pembayaran) ===========
  void _confirmPayment() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Pembayaran'),
        content: Text(
          'Total belanja ${currency.format(totalTransaction)}. Proses pembayaran?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(cart.clear);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Transaksi Berhasil!')),
              );
            },
            child: const Text('Ya'),
          ),
        ],
      ),
    );
  }
  // =========== SOAL 2 END ===========

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('KasirKita'),
        actions: [
          IconButton(
            tooltip: 'Kosongkan keranjang',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(cart.clear),
          ),
        ],
      ),
      body: Column(
        children: [
          // Total harga
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            color: colors.primary,
            child: Column(
              children: [
                Text(
                  'Total Transaksi',
                  style: TextStyle(color: colors.onPrimary),
                ),
                Text(
                  currency.format(totalTransaction),
                  style: TextStyle(
                    color: colors.onPrimary,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          // Daftar keranjang
          Expanded(
            child: cart.isEmpty
                ? const Center(child: Text('Keranjang kosong. Scan produk!'))
                : ListView.builder(
                    itemCount: cart.length,
                    itemBuilder: (context, index) {
                      final item = cart[index];
                      // =========== SOAL 3 (Hapus Per Item dengan Dismissible) ===========
                      return Dismissible(
                        key: ValueKey(item.product.code),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) {
                          final removedName = item.product.name;
                          setState(() => cart.removeAt(index));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('$removedName dihapus dari keranjang'),
                            ),
                          );
                        },
                        // =========== SOAL 1 (Tampilan Daftar dengan Qty dan Subtotal) ===========
                        child: ListTile(
                          leading: const Icon(Icons.shopping_bag),
                          title: Text('${item.quantity}x ${item.product.name}'),
                          subtitle: Text(item.product.code),
                          trailing: Text(currency.format(item.subtotal)),
                        ),
                        // =========== SOAL 1 END ===========
                      );
                      // =========== SOAL 3 END ===========
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openScanner,
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Scan Produk'),
      ),
      // =========== SOAL 2 (Tombol Bayar Sekarang di Bagian Bawah) ===========
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: cart.isEmpty ? null : _confirmPayment,
              icon: const Icon(Icons.payment),
              label: const Text(
                'Bayar Sekarang',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
      // =========== SOAL 2 END ===========
    );
  }
}
