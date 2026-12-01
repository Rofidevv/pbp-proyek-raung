import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Motif identitas LaporFas: warna tingkat urgensi/kelayakan (tabel DESIGN.md).
/// Teks selalu ikut tampil, jadi informasinya tidak bergantung pada warna saja.
class LabelTingkat extends StatelessWidget {
  const LabelTingkat(this.teks, {super.key, required this.tingkat});

  final String teks;

  /// 0 = biasa, 1 = perlu perhatian, 2 = mendesak. Sama dengan `index` Urgensi dan KelayakanRuang.
  final int tingkat;

  @override
  Widget build(BuildContext context) {
    final g = gelap(context);
    final (latar, isi) = switch (tingkat) {
      2 => g ? (const Color(0xFF93000A), const Color(0xFFFFDAD6)) : (const Color(0xFFFFDAD6), const Color(0xFF93000A)),
      1 => (const Color(0xFFFFC107), const Color(0xFF6D5100)),
      _ => g ? (const Color(0xFF343535), const Color(0xFFC7C6C7)) : (const Color(0xFFE3E2E2), const Color(0xFF464747)),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(6)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(teks, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isi)),
      ),
    );
  }
}
