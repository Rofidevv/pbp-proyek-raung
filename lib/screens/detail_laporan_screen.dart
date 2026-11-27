import 'package:flutter/material.dart';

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
    final messenger = ScaffoldMessenger.of(context);
    try {
      final baru = await dukung(_laporan.id, nim);
      didukungSaya.add(baru.id);
      if (mounted) setState(() => _laporan = baru);
    } catch (e) {
      if (e is ApiGagal && e.kode == 409) didukungSaya.add(_laporan.id);
      messenger.showSnackBar(SnackBar(content: Text(pesanGalat(e))));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _laporan.dibuatPada;
    Widget baris(String label, Widget isi) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              SizedBox(width: 100, child: Text(label)),
              Expanded(child: Align(alignment: Alignment.centerLeft, child: isi)),
            ],
          ),
        );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(_laporan.judul, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        baris('Ruang', Text(_laporan.ruang)),
        baris('Status', Text(_laporan.status.label)),
        baris('Urgensi', LabelTingkat(_laporan.urgensi.label, tingkat: _laporan.urgensi.index)),
        baris('Dukungan', Text('${_laporan.dukungan}')),
        if (hpAndroid)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: FilledButton.tonal(
              onPressed: _sudah || _mengirim ? null : _dukung,
              child: Text(_sudah ? 'Sudah didukung' : 'Saya juga mengalami'),
            ),
          ),
        baris('Dibuat', Text('${d.day}/${d.month}/${d.year}')),
        const SizedBox(height: 12),
        Text(_laporan.deskripsi),
      ],
    );
  }
}

class DetailLaporanScreen extends StatelessWidget {
  const DetailLaporanScreen({super.key, required this.laporan});

  final Laporan laporan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Laporan')),
      body: DetailLaporan(laporan: laporan),
    );
  }
}
