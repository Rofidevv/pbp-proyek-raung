import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../tema.dart';
import 'label_tingkat.dart';

/// Blok hijau ala pelat pintu: gedung, status kelayakan, dan kode ruang besar.
class PelatRuang extends StatelessWidget {
  const PelatRuang(this.ruang, {super.key, this.kecil = false, this.bawah});

  final Ruang ruang;
  final bool kecil;
  final Widget? bawah;

  @override
  Widget build(BuildContext context) {
    final w = warnaPelat(context);
    final ukuran = kecil ? 32.0 : 56.0;
    return DecoratedBox(
      decoration: BoxDecoration(color: w.latar, borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: EdgeInsets.all(kecil ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(ruang.gedung, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: w.teks)),
                ),
                LabelTingkat(ruang.statusKelayakan.label, tingkat: ruang.statusKelayakan.index),
              ],
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: kecil ? 4 : 12),
              child: Text(
                ruang.kode,
                style: TextStyle(
                  fontSize: ukuran,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.02 * ukuran,
                  height: 1.1,
                  color: w.kode,
                ),
              ),
            ),
            if (bawah != null) DefaultTextStyle.merge(style: TextStyle(fontSize: 14, color: w.teks), child: bawah!),
          ],
        ),
      ),
    );
  }
}

Widget jadwalRuang(Ruang r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final j in r.jadwalPakai.split('; '))
          Text(j.replaceAllMapped(RegExp(r'(\d)-(\d)'), (m) => '${m[1]}–${m[2]}')),
      ],
    );
