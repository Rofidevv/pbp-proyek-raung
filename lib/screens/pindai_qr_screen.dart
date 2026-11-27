import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Halaman kamera milik layar Pindai QR/Detail Ruang; mengembalikan isi QR.
class PindaiQrScreen extends StatefulWidget {
  const PindaiQrScreen({super.key});

  @override
  State<PindaiQrScreen> createState() => _PindaiQrScreenState();
}

class _PindaiQrScreenState extends State<PindaiQrScreen> {
  bool _selesai = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pindai QR Ruang')),
      body: MobileScanner(
        onDetect: (capture) {
          final kode = capture.barcodes.firstOrNull?.rawValue;
          if (kode == null || _selesai) return;
          _selesai = true;
          Navigator.pop(context, kode);
        },
      ),
    );
  }
}
