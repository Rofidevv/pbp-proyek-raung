import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import 'label_tingkat.dart';

FTile barisLaporan(
  Laporan l, {
  bool tampilRuang = true,
  bool terpilih = false,
  // Kabar mengganti jumlah dukungan dengan tanggal perubahan.
  String? keterangan,
  required VoidCallback onPress,
}) =>
    FTile(
      // FTile tidak memberi latar untuk selected, jadi judul ditebalkan sebagai penanda.
      title: Text(
        l.judul,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: terpilih ? const TextStyle(fontWeight: FontWeight.w700) : null,
      ),
      subtitle: Wrap(
        spacing: 12,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (tampilRuang) FBadge(variant: FBadgeVariant.secondary, child: Text(l.ruang)),
          Text(l.status.label),
          Text(keterangan ?? '${l.dukungan} mengalami'),
        ],
      ),
      suffix: LabelTingkat(l.urgensi.label, tingkat: l.urgensi.index),
      selected: terpilih,
      onPress: onPress,
    );
