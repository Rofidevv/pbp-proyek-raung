import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../sesi.dart';
import '../widgets/baris_laporan.dart';
import '../widgets/label_tingkat.dart';
import '../widgets/pesan_galat.dart';
import '../widgets/pilihan.dart';
import 'detail_laporan_screen.dart';
import 'rekap_gedung_screen.dart';

// Urgensi tertinggi dulu, lalu yang paling lama menunggu; dukungan tidak ikut supaya laporan lama tidak tersalip.
int _urutAntrean(Laporan a, Laporan b) {
  final u = b.urgensi.index.compareTo(a.urgensi.index);
  if (u != 0) return u;
  final t = a.dibuatPada.compareTo(b.dibuatPada);
  return t != 0 ? t : a.id.compareTo(b.id);
}

class DasborSarprasScreen extends StatefulWidget {
  const DasborSarprasScreen({super.key});

  @override
  State<DasborSarprasScreen> createState() => _DasborSarprasScreenState();
}

class _DasborSarprasScreenState extends State<DasborSarprasScreen> {
  Urgensi? _filter; // null = Semua
  List<Laporan>? _semua;
  String? _galat;
  int? _terpilihId;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final semua = await ambilLaporan();
      if (mounted) setState(() => _semua = semua);
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  // Hasil PATCH dari panel; antrean diurut ulang tanpa memuat ulang dari server.
  void _ganti(Laporan baru) => setState(() => _semua = [for (final l in _semua!) l.id == baru.id ? baru : l]);

  Widget _isi() {
    final semua = _semua;
    if (_galat != null) return PesanGalat(_galat!, onCobaLagi: _muat);
    if (semua == null) return const Center(child: FCircularProgress());
    final antrean = [
      for (final l in semua)
        if (l.status == StatusLaporan.menunggu || l.status == StatusLaporan.diproses) l,
    ]..sort(_urutAntrean);
    final tersaring = [for (final l in antrean) if (_filter == null || l.urgensi == _filter) l];
    Widget chip(Urgensi? u, String teks) => pilihan(teks, terpilih: _filter == u, onPress: () => setState(() => _filter = u));
    return LayoutBuilder(
      builder: (context, constraints) {
        // Mulai 960 tabel enam kolom dan panel 320 muat berdampingan.
        final berdampingan = desktop && constraints.maxWidth >= 960;
        final terpilih = tersaring.where((l) => l.id == _terpilihId).firstOrNull ?? tersaring.firstOrNull;
        void buka(Laporan l) {
          if (berdampingan) return setState(() => _terpilihId = l.id);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailLaporanScreen(laporan: l, onDiubahSarpras: desktop ? _ganti : null),
            ),
          );
        }

        final daftar = ListView(
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                chip(null, 'Semua ${antrean.length}'),
                for (final u in Urgensi.values.reversed) chip(u, '${u.label} ${antrean.where((l) => l.urgensi == u).length}'),
              ],
            ),
            const SizedBox(height: 16),
            if (tersaring.isEmpty)
              const Text('Tidak ada laporan di antrean ini.')
            else if (constraints.maxWidth >= 840)
              // DataTable butuh ancestor Material; FScaffold tidak menyediakannya.
              Material(
                type: MaterialType.transparency,
                child: DataTable(
                  showCheckboxColumn: false,
                  horizontalMargin: 12,
                  columnSpacing: 16,
                  columns: const [
                    DataColumn(label: Text('Urgensi')),
                    DataColumn(label: Text('Ruang')),
                    // Satu-satunya kolom lentur, supaya tabel muat di samping panel.
                    DataColumn(label: Text('Judul'), columnWidth: FlexColumnWidth()),
                    DataColumn(label: Text('Dilaporkan')),
                    DataColumn(label: Text('Mengalami'), numeric: true),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: [
                    for (final l in tersaring)
                      DataRow(
                        selected: berdampingan && l.id == terpilih?.id,
                        onSelectChanged: (_) => buka(l),
                        cells: [
                          DataCell(LabelTingkat(l.urgensi.label, tingkat: l.urgensi.index)),
                          DataCell(Text(l.ruang)),
                          DataCell(Text(l.judul, maxLines: 2, overflow: TextOverflow.ellipsis)),
                          DataCell(Text(tanggal(l.dibuatPada))),
                          DataCell(Text('${l.dukungan}')),
                          DataCell(Text(l.status.label)),
                        ],
                      ),
                  ],
                ),
              )
            else
              FTileGroup(children: [for (final l in tersaring) barisLaporan(l, onPress: () => buka(l))]),
          ],
        );
        if (!berdampingan || terpilih == null) return daftar;
        return Row(
          children: [
            Expanded(child: daftar),
            const FDivider(axis: Axis.vertical),
            SizedBox(
              width: 320,
              child: DetailLaporan(key: ValueKey(terpilih.id), laporan: terpilih, onDiubahSarpras: _ganti),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      header: FHeader(
        title: const Text('Dasbor Sarpras'),
        suffixes: [
          if (desktop)
            FHeaderAction(
              icon: const Icon(FLucideIcons.building2),
              semanticsLabel: 'Rekap per gedung',
              onPress: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RekapGedungScreen())),
            ),
          FHeaderAction(icon: const Icon(FLucideIcons.refreshCw), semanticsLabel: 'Muat ulang', onPress: _muat),
        ],
      ),
      child: _isi(),
    );
  }
}
