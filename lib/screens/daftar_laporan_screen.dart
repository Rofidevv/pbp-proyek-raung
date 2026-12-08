import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../widgets/baris_laporan.dart';
import '../widgets/pesan_galat.dart';
import 'detail_laporan_screen.dart';

class DaftarLaporanScreen extends StatefulWidget {
  const DaftarLaporanScreen({super.key});

  @override
  State<DaftarLaporanScreen> createState() => _DaftarLaporanScreenState();
}

class _DaftarLaporanScreenState extends State<DaftarLaporanScreen> {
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

  Widget _daftar(List<Laporan> semua, Laporan terpilih, {required bool berdampingan}) {
    return ListView(
      children: [
        FTileGroup(
          children: [
            for (final l in semua)
              barisLaporan(
                l,
                terpilih: berdampingan && l.id == terpilih.id,
                onPress: berdampingan
                    ? () => setState(() => _terpilihId = l.id)
                    : () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => DetailLaporanScreen(laporan: l)),
                        );
                        if (mounted) _muat();
                      },
              ),
          ],
        ),
      ],
    );
  }

  Widget _isi() {
    final semua = _semua;
    if (_galat != null) return PesanGalat(_galat!, onCobaLagi: _muat);
    if (semua == null) return const Center(child: FCircularProgress());
    if (semua.isEmpty) return const Center(child: Text('Belum ada laporan.'));
    final terpilih = semua.firstWhere((l) => l.id == _terpilihId, orElse: () => semua.first);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Kartu #18: >= 840 berdampingan; di bawahnya (termasuk 600-839) satu panel.
        if (constraints.maxWidth >= 840) {
          return Row(
            children: [
              SizedBox(width: 360, child: _daftar(semua, terpilih, berdampingan: true)),
              const FDivider(axis: Axis.vertical),
              Expanded(child: DetailLaporan(key: ValueKey(terpilih.id), laporan: terpilih, onDihapus: _muat, onDiubah: _muat)),
            ],
          );
        }
        return _daftar(semua, terpilih, berdampingan: false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      header: FHeader(
        title: const Text('Daftar Laporan'),
        suffixes: [
          FHeaderAction(icon: const Icon(FLucideIcons.refreshCw), semanticsLabel: 'Muat ulang', onPress: _muat),
        ],
      ),
      child: _isi(),
    );
  }
}
