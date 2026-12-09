import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../lokal.dart';
import '../models.dart';
import '../sesi.dart';
import '../widgets/baris_laporan.dart';
import '../widgets/pesan_galat.dart';
import '../widgets/pilihan.dart';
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
  StatusLaporan? _status; // null = semua
  Urgensi? _urgensi; // null = semua
  bool _luring = false;
  late final _dengar = Listenable.merge([ruangAktif, antrean]);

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
      if (mounted) {
        setState(() {
          _semua = semua;
          _luring = false;
        });
      }
    } catch (e) {
      final lama = laporanTersimpan();
      if (mounted) {
        setState(() {
          if (lama == null) {
            _galat = pesanGalat(e);
          } else {
            _semua = lama;
            _luring = true;
          }
        });
      }
    }
  }

  Future<void> _isiNim() async {
    await mintaNim(context);
    if (mounted) setState(() {});
  }

  List<Widget> _filter({required bool berdampingan}) {
    Widget grup(List<Widget> chip) => berdampingan
        ? Wrap(spacing: 8, runSpacing: 8, children: chip)
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, c) in chip.indexed) ...[if (i > 0) const SizedBox(width: 8), c],
              ],
            ),
          );
    final ruang = ruangAktif.value;
    return [
      grup([
        pilihan('Semua status', terpilih: _status == null, onPress: () => setState(() => _status = null)),
        for (final s in StatusLaporan.values)
          pilihan(s.label, terpilih: _status == s, onPress: () => setState(() => _status = s)),
      ]),
      const SizedBox(height: 8),
      grup([
        pilihan('Semua urgensi', terpilih: _urgensi == null, onPress: () => setState(() => _urgensi = null)),
        for (final u in Urgensi.values.reversed)
          pilihan(u.label, terpilih: _urgensi == u, onPress: () => setState(() => _urgensi = u)),
      ]),
      // Daftar tidak memegang daftar ruang, jadi baris ini hanya muncul saat ada ruang aktif.
      if (ruang != null) ...[
        const SizedBox(height: 8),
        grup([
          pilihan('Semua ruang', terpilih: false, onPress: () => ruangAktif.value = null),
          pilihan(ruang, terpilih: true, onPress: () {}),
        ]),
      ],
    ];
  }

  Widget _daftar(List<Laporan> semua, List<Laporan> tersaring, Laporan? terpilih, {required bool berdampingan}) {
    FTile baris(Laporan l, {String? keterangan}) => barisLaporan(
          l,
          keterangan: keterangan,
          terpilih: berdampingan && l.id == terpilih?.id,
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
    final tunda = antrean.value;
    return ListView(
      children: [
        if (_luring) ...[
          Row(
            children: [
              Icon(FLucideIcons.wifiOff, size: 16, color: redup),
              const SizedBox(width: 8),
              Text('Luring - data terakhir', style: TextStyle(color: redup)),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (tunda.isNotEmpty) ...[
          Row(
            children: [
              const Text('Menunggu dikirim', style: judulBagian),
              const SizedBox(width: 8),
              FBadge(variant: FBadgeVariant.secondary, child: Text('${tunda.length}')),
            ],
          ),
          const SizedBox(height: 12),
          FTileGroup(
            children: [
              for (final t in tunda)
                FTile(
                  title: Text(t.judul, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FBadge(variant: FBadgeVariant.secondary, child: Text(t.ruang)),
                      if (t.galat case final g?) Text(g, style: TextStyle(color: context.theme.colors.error)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
        ],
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
        ..._filter(berdampingan: berdampingan),
        const SizedBox(height: 16),
        if (tersaring.isEmpty)
          Text('Tidak ada laporan untuk filter ini', style: TextStyle(color: redup))
        else
          FTileGroup(children: [for (final l in tersaring) baris(l)]),
      ],
    );
  }

  Widget _isi() {
    final semua = _semua;
    if (_galat != null) return PesanGalat(_galat!, onCobaLagi: _muat);
    if (semua == null) return const Center(child: FCircularProgress());
    if (semua.isEmpty) return const Center(child: Text('Belum ada laporan.'));
    final ruang = ruangAktif.value;
    final tersaring = [
      for (final l in semua)
        if ((_status == null || l.status == _status) &&
            (_urgensi == null || l.urgensi == _urgensi) &&
            (ruang == null || l.ruang == ruang))
          l,
    ];
    final terpilih = tersaring.where((l) => l.id == _terpilihId).firstOrNull ?? tersaring.firstOrNull;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Kartu #18: >= 840 berdampingan; di bawahnya (termasuk 600-839) satu panel.
        if (constraints.maxWidth >= 840) {
          return Row(
            children: [
              SizedBox(width: 360, child: _daftar(semua, tersaring, terpilih, berdampingan: true)),
              const FDivider(axis: Axis.vertical),
              Expanded(
                child: terpilih == null ? const SizedBox() : DetailLaporan(key: ValueKey(terpilih.id), laporan: terpilih),
              ),
            ],
          );
        }
        return _daftar(semua, tersaring, terpilih, berdampingan: false);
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
      child: ListenableBuilder(listenable: _dengar, builder: (context, _) => _isi()),
    );
  }
}
