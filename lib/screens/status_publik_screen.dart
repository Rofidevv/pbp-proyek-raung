import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../widgets/pelat_ruang.dart';
import '../widgets/label_tingkat.dart';
import '../widgets/pesan_galat.dart';

class StatusPublikScreen extends StatefulWidget {
  /// Kode dari ?ruang= di URL web (R-12); null = semua ruang.
  final String? ruang;

  const StatusPublikScreen({super.key, this.ruang});

  @override
  State<StatusPublikScreen> createState() => _StatusPublikScreenState();
}

class _StatusPublikScreenState extends State<StatusPublikScreen> {
  List<Ruang>? _ruang;
  List<Laporan> _laporan = [];
  String? _galat;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _muat();
    // Angka dukungan di web paling lambat 10 detik sama dengan Android (#3).
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _muat());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final kode = widget.ruang;
      var ruang = await ambilRuang();
      if (kode != null) ruang = [for (final r in ruang) if (r.kode == kode) r];
      // Kontrak R-12: GET /ruang/{kode}/laporan, hanya untuk ruang yang dikenal (selain itu server membalas 404).
      final laporan = kode == null ? await ambilLaporan() : ruang.isEmpty ? <Laporan>[] : await ambilLaporanRuang(kode);
      if (!mounted) return;
      setState(() {
        _ruang = ruang;
        _laporan = laporan;
        _galat = null;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  Widget _kartu(Ruang r, double lebar) {
    final c = context.theme.colors;
    final terbuka = [for (final l in _laporan) if (l.ruang == r.kode && l.status != StatusLaporan.ditutup) l];
    return SizedBox(
      width: lebar,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PelatRuang(r, kecil: true, bawah: Text('${terbuka.length} laporan terbuka')),
            ColoredBox(
              color: c.card,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: terbuka.isEmpty
                      ? [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text('Tidak ada laporan terbuka', style: TextStyle(color: c.mutedForeground)),
                          ),
                        ]
                      : [
                          for (final (i, l) in terbuka.indexed) ...[
                            if (i > 0) const FDivider(style: .delta(padding: .value(EdgeInsets.zero))),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(l.judul, style: const TextStyle(fontSize: 14)),
                                        // Matriks R-09 web: Detail tidak ada, jadi status, urgensi, dan dukungan tampil di daftar.
                                        Text(
                                          '${l.status.label} · ${l.dukungan} mengalami',
                                          style: TextStyle(fontSize: 14, color: c.mutedForeground),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  LabelTingkat(l.urgensi.label, tingkat: l.urgensi.index),
                                ],
                              ),
                            ),
                          ],
                        ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ruang = _ruang;
    return FScaffold(
      header: FHeader(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Status Publik'),
            Text(
              'Diperbarui otomatis tiap 5 detik',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: context.theme.colors.mutedForeground),
            ),
          ],
        ),
      ),
      child: _galat != null
          ? PesanGalat(_galat!, onCobaLagi: _muat)
          : ruang == null
              ? const Center(child: FCircularProgress())
              : ruang.isEmpty
                  ? Center(child: Text('Ruang tidak ditemukan', style: TextStyle(color: context.theme.colors.mutedForeground)))
                  : ListView(
                      children: [
                        if (kIsWeb) ...[
                          Text('Lapor lewat aplikasi LaporFas di Android.', style: TextStyle(color: context.theme.colors.mutedForeground)),
                          const SizedBox(height: 16),
                        ],
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final kolom = (constraints.maxWidth / 296).floor().clamp(1, 4);
                            final w = (constraints.maxWidth - 16 * (kolom - 1)) / kolom;
                            return Wrap(spacing: 16, runSpacing: 16, children: [for (final r in ruang) _kartu(r, w)]);
                          },
                        ),
                      ],
                    ),
    );
  }
}
