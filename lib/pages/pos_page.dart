import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/product_model.dart';
import '../services/payment_qr_server.dart';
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

  int get totalItems => cart.fold(0, (sum, item) => sum + item.quantity);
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

  // =========== SOAL 1 (Tambah & Kurangi Kuantitas Langsung di Keranjang) ===========
  void _incrementQuantity(int index) {
    setState(() {
      cart[index].quantity++;
    });
  }

  void _decrementQuantity(int index) {
    final item = cart[index];
    if (item.quantity > 1) {
      setState(() {
        item.quantity--;
      });
    } else {
      final removedName = item.product.name;
      setState(() {
        cart.removeAt(index);
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('$removedName dihapus dari keranjang')),
        );
    }
  }
  // =========== SOAL 1 END ===========

  // =========== SOAL 2 (Dialog Konfirmasi & QR Code Pembayaran Otomatis) ===========
  Future<void> _confirmPayment() async {
    final formattedTotal = currency.format(totalTransaction);
    final paid = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PaymentQrDialog(
        formattedTotal: formattedTotal,
        totalItems: totalItems,
      ),
    );

    if (paid == true && mounted) {
      setState(cart.clear);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Transaksi Berhasil!')),
        );
    }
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
                        // =========== SOAL 1 (Tampilan Daftar dengan Qty, Subtotal & Tombol +/-) ===========
                        child: ListTile(
                          leading: const Icon(Icons.shopping_bag),
                          title: Text('${item.quantity}x ${item.product.name}'),
                          subtitle: Text(
                            '${item.product.code} • ${currency.format(item.subtotal)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Kurangi kuantitas',
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => _decrementQuantity(index),
                              ),
                              Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Tambah kuantitas',
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => _incrementQuantity(index),
                              ),
                            ],
                          ),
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
              icon: const Icon(Icons.qr_code_2),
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

// =========== SOAL 2 (Widget Dialog QR Pembayaran Otomatis) ===========
class _PaymentQrDialog extends StatefulWidget {
  final String formattedTotal;
  final int totalItems;

  const _PaymentQrDialog({
    required this.formattedTotal,
    required this.totalItems,
  });

  @override
  State<_PaymentQrDialog> createState() => _PaymentQrDialogState();
}

class _PaymentQrDialogState extends State<_PaymentQrDialog> {
  final PaymentQrServer _paymentServer = PaymentQrServer();
  String? _paymentUrl;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _startPaymentServer();
  }

  Future<void> _startPaymentServer() async {
    try {
      final url = await _paymentServer.start(
        formattedTotal: widget.formattedTotal,
        totalItems: widget.totalItems,
        onPaid: _finishPayment,
      );
      if (!mounted) return;
      setState(() {
        _paymentUrl = url ?? 'KASIRKITA|PAY|${widget.formattedTotal}';
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _paymentUrl = 'KASIRKITA|PAY|${widget.formattedTotal}';
      });
    }
  }

  void _finishPayment() {
    if (_completed || !mounted) return;
    _completed = true;
    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    _paymentServer.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final maxByWidth = screenSize.width * 0.55;
    final maxByHeight = screenSize.height * 0.34;
    final qrSize = (maxByWidth < maxByHeight ? maxByWidth : maxByHeight).clamp(
      180.0,
      260.0,
    );

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Konfirmasi Pembayaran',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                'Total belanja ${widget.formattedTotal}. Proses pembayaran?',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              if (_paymentUrl != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: QrImageView(
                    data: _paymentUrl!,
                    size: qrSize,
                    version: QrVersions.auto,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                const Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    Text(
                      'Scan QR dengan iPhone untuk bayar otomatis',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                  ],
                ),
              ] else ...[
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _finishPayment,
                    child: const Text('Ya'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// =========== SOAL 2 END ===========
