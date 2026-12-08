import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../sesi.dart';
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
    laporanBerubah.addListener(_muat);
  }

  @override
  void dispose() {
    laporanBerubah.removeListener(_muat);
    super.dispose();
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

  Future<void> _isiNim() async {
    await mintaNim(context);
    if (mounted) setState(() {});
  }

  Widget _daftar(List<Laporan> semua, Laporan terpilih, {required bool berdampingan}) {
    FTile baris(Laporan l, {String? keterangan}) => barisLaporan(
          l,
          keterangan: keterangan,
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
        );
    final nim = nimSaya;
    // Laporan milik NIM sesi ini yang sudah Selesai dan menunggu diperiksa pelapor; perubahan terbaru dulu.
    final kabar = [for (final l in semua) if (l.nimPelapor == nim && l.status == StatusLaporan.selesai) l]
      ..sort((a, b) => b.diubahPada.compareTo(a.diubahPada));
    final redup = context.theme.colors.mutedForeground;
    const judulBagian = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    return ListView(
      children: [
        if (hpAndroid) ...[
          Row(
            children: [
              const Text('Kabar', style: judulBagian),
              if (nim != null) ...[
                const SizedBox(width: 8),
                FBadge(variant: FBadgeVariant.secondary, child: Text('${kabar.length}')),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (nim == null) ...[
            Text('Isi NIM untuk melihat laporanmu yang sudah selesai diperbaiki.', style: TextStyle(color: redup)),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FButton(
                variant: FButtonVariant.outline,
                mainAxisSize: MainAxisSize.min,
                onPress: _isiNim,
                child: const Text('Isi NIM'),
              ),
            ),
          ] else if (kabar.isEmpty)
            Text('Belum ada laporanmu yang selesai diperbaiki.', style: TextStyle(color: redup))
          else
            FTileGroup(
              children: [for (final l in kabar) baris(l, keterangan: 'Diperbarui ${tanggal(l.diubahPada)}')],
            ),
          const SizedBox(height: 24),
          const Text('Semua laporan', style: judulBagian),
          const SizedBox(height: 12),
        ],
        FTileGroup(children: [for (final l in semua) baris(l)]),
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
              Expanded(child: DetailLaporan(key: ValueKey(terpilih.id), laporan: terpilih)),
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
