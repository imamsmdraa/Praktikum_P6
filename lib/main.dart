import 'package:material_ui/material_ui.dart';

import 'pages/catalog_page.dart';
import 'pages/pos_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KasirKita',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blue),
      home: const MainMenu(),
    );
  }
}

class MainMenu extends StatelessWidget {
  const MainMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sistem Kasir')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const POSPage()),
              ),
              icon: const Icon(Icons.point_of_sale),
              label: const Text('Masuk ke Mesin Kasir'),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CatalogPage()),
              ),
              icon: const Icon(Icons.qr_code),
              label: const Text('Lihat Katalog (Sumber QR)'),
            ),
          ],
        ),
      ),
    );
  }
}
