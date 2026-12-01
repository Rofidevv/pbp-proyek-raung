import 'dart:async';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../widgets/pelat_ruang.dart';
import '../widgets/pesan_galat.dart';

class StatusPublikScreen extends StatefulWidget {
  const StatusPublikScreen({super.key});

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
      final ruang = await ambilRuang();
      final laporan = await ambilLaporan();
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
                                  Expanded(child: Text(l.judul, style: const TextStyle(fontSize: 14))),
                                  Text(
                                    '${l.dukungan} mengalami',
                                    style: TextStyle(fontSize: 14, color: c.mutedForeground),
                                  ),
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
              : ListView(
                  children: [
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
