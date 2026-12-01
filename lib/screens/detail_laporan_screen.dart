import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../sesi.dart';
import '../widgets/label_tingkat.dart';

/// Isi detail tanpa Scaffold; dipakai di panel kanan Daftar dan di halaman push.
class DetailLaporan extends StatefulWidget {
  const DetailLaporan({super.key, required this.laporan});

  final Laporan laporan;

  @override
  State<DetailLaporan> createState() => _DetailLaporanState();
}

class _DetailLaporanState extends State<DetailLaporan> {
  late Laporan _laporan = widget.laporan;
  bool _mengirim = false;

  bool get _sudah => didukungSaya.contains(_laporan.id) || _laporan.nimPelapor == nimSaya;

  Future<void> _dukung() async {
    final nim = await mintaNim(context);
    if (nim == null || !mounted) return;
    setState(() => _mengirim = true);
    try {
      final baru = await dukung(_laporan.id, nim);
      didukungSaya.add(baru.id);
      if (mounted) setState(() => _laporan = baru);
    } catch (e) {
      if (e is ApiGagal && e.kode == 409) didukungSaya.add(_laporan.id);
      if (mounted) showFToast(context: context, title: Text(pesanGalat(e)));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _laporan.dibuatPada;
    final redup = context.theme.colors.mutedForeground;
    Widget baris(String label, Widget isi) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(width: 100, child: Text(label, style: TextStyle(color: redup))),
              Expanded(child: Align(alignment: Alignment.centerLeft, child: isi)),
            ],
          ),
        );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: LabelTingkat(_laporan.urgensi.label, tingkat: _laporan.urgensi.index),
        ),
        const SizedBox(height: 8),
        Text(_laporan.judul, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.25)),
        const SizedBox(height: 12),
        baris('Ruang', FBadge(variant: FBadgeVariant.secondary, child: Text(_laporan.ruang))),
        baris('Dibuat', Text('${d.day}/${d.month}/${d.year}')),
        const SizedBox(height: 16),
        _JejakStatus(_laporan.status),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) {
                final masuk = child.key == ValueKey(_laporan.dukungan);
                return ClipRect(
                  child: SlideTransition(
                    position: Tween(begin: Offset(0, masuk ? 1 : -1), end: Offset.zero).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                );
              },
              child: Text(
                '${_laporan.dukungan}',
                key: ValueKey(_laporan.dukungan),
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
            Text('orang mengalami ini', style: TextStyle(color: redup)),
          ],
        ),
        if (hpAndroid) ...[
          const SizedBox(height: 12),
          FButton(
            variant: FButtonVariant.secondary,
            onPress: _sudah || _mengirim ? null : _dukung,
            child: Text(_sudah ? 'Sudah didukung' : 'Saya juga mengalami'),
          ),
        ],
        const SizedBox(height: 16),
        Text(_laporan.deskripsi, style: const TextStyle(height: 1.6)),
      ],
    );
  }
}

/// Empat langkah status sebagai titik bersambung; langkah yang sudah dilewati berwarna primary.
class _JejakStatus extends StatelessWidget {
  const _JejakStatus(this.status);

  final StatusLaporan status;

  @override
  Widget build(BuildContext context) {
    final c = context.theme.colors;
    final n = StatusLaporan.values.length;
    Widget garis(Color warna) => Expanded(child: Container(height: 2, color: warna));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in StatusLaporan.values)
          Expanded(
            child: Semantics(
              selected: s == status,
              child: Column(
                children: [
                  Row(
                    children: [
                      garis(s.index == 0 ? Colors.transparent : (s.index <= status.index ? c.primary : c.border)),
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: s.index <= status.index ? c.primary : c.border,
                        ),
                      ),
                      garis(s.index == n - 1 ? Colors.transparent : (s.index < status.index ? c.primary : c.border)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.label,
                    style: TextStyle(fontSize: 12, fontWeight: s == status ? FontWeight.w700 : FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class DetailLaporanScreen extends StatelessWidget {
  const DetailLaporanScreen({super.key, required this.laporan});

  final Laporan laporan;

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      header: FHeader.nested(
        title: const Text('Detail Laporan'),
        prefixes: [FHeaderAction.back(semanticsLabel: 'Kembali', onPress: () => Navigator.pop(context))],
      ),
      child: DetailLaporan(laporan: laporan),
    );
  }
}
