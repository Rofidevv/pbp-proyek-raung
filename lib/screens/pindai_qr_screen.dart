import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Isi QR pintu: URL web publik `...?ruang=<kode>` (R-13), atau kode polos dari QR lama.
String kodeDariQr(String isi) {
  final t = isi.trim();
  return Uri.tryParse(t)?.queryParameters['ruang'] ?? t;
}

/// Halaman kamera milik layar Ruang; mengembalikan isi QR.
class PindaiQrScreen extends StatefulWidget {
  const PindaiQrScreen({super.key});

  @override
  State<PindaiQrScreen> createState() => _PindaiQrScreenState();
}

class _PindaiQrScreenState extends State<PindaiQrScreen> {
  bool _selesai = false;

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      childPad: false,
      header: FHeader.nested(
        title: const Text('Pindai QR'),
        prefixes: [FHeaderAction.back(semanticsLabel: 'Kembali', onPress: () => Navigator.pop(context))],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            onDetect: (capture) {
              final kode = capture.barcodes.firstOrNull?.rawValue;
              if (kode == null || _selesai) return;
              _selesai = true;
              Navigator.pop(context, kodeDariQr(kode));
            },
          ),
          Center(
            child: SizedBox(
              width: 240,
              height: 240,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF8FD5BA), width: 3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 16,
            right: 16,
            bottom: 32,
            child: Text(
              'Arahkan kamera ke QR di pintu ruang',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFFE6EFEB),
                shadows: [Shadow(blurRadius: 4, color: Colors.black)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
