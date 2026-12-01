import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../data_contoh.dart';
import '../models.dart';
import '../widgets/baris_laporan.dart';
import '../widgets/label_tingkat.dart';
import 'detail_laporan_screen.dart';

class DasborSarprasScreen extends StatefulWidget {
  const DasborSarprasScreen({super.key});

  @override
  State<DasborSarprasScreen> createState() => _DasborSarprasScreenState();
}

class _DasborSarprasScreenState extends State<DasborSarprasScreen> {
  Urgensi? _filter; // null = Semua

  @override
  Widget build(BuildContext context) {
    final antrean = laporanContoh
        .where((l) => l.status == StatusLaporan.menunggu || l.status == StatusLaporan.diproses)
        .toList()
      ..sort((a, b) {
        final u = b.urgensi.index.compareTo(a.urgensi.index);
        return u != 0 ? u : b.dukungan.compareTo(a.dukungan);
      });
    final tersaring = [for (final l in antrean) if (_filter == null || l.urgensi == _filter) l];
    void buka(Laporan l) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => DetailLaporanScreen(laporan: l)));
    // Semantics, bukan FButton.selected: state selected mencerahkan primary sampai kontras 4.38.
    Widget chip(Urgensi? u, String teks) => Semantics(
          selected: _filter == u,
          child: FButton(
            mainAxisSize: MainAxisSize.min,
            variant: _filter == u ? FButtonVariant.primary : FButtonVariant.secondary,
            onPress: () => setState(() => _filter = u),
            child: Text(teks),
          ),
        );
    return FScaffold(
      header: FHeader(title: const Text('Dasbor Sarpras')),
      child: ListView(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              chip(null, 'Semua ${antrean.length}'),
              for (final u in Urgensi.values.reversed)
                chip(u, '${u.label} ${antrean.where((l) => l.urgensi == u).length}'),
            ],
          ),
          const SizedBox(height: 16),
          if (tersaring.isEmpty)
            const Text('Tidak ada laporan di antrean ini.')
          else
            LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth >= 840
                  // DataTable butuh ancestor Material; FScaffold tidak menyediakannya.
                  ? Material(
                      type: MaterialType.transparency,
                      child: DataTable(
                        showCheckboxColumn: false,
                        columns: const [
                          DataColumn(label: Text('Ruang')),
                          DataColumn(label: Text('Judul')),
                          DataColumn(label: Text('Urgensi')),
                          DataColumn(label: Text('Mengalami'), numeric: true),
                          DataColumn(label: Text('Status')),
                        ],
                        rows: [
                          for (final l in tersaring)
                            DataRow(
                              onSelectChanged: (_) => buka(l),
                              cells: [
                                DataCell(Text(l.ruang)),
                                DataCell(Text(l.judul)),
                                DataCell(LabelTingkat(l.urgensi.label, tingkat: l.urgensi.index)),
                                DataCell(Text('${l.dukungan}')),
                                DataCell(Text(l.status.label)),
                              ],
                            ),
                        ],
                      ),
                    )
                  : FTileGroup(children: [for (final l in tersaring) barisLaporan(l, onPress: () => buka(l))]),
            ),
        ],
      ),
    );
  }
}
