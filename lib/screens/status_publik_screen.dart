import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../widgets/label_tingkat.dart';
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

  @override
  Widget build(BuildContext context) {
    final ruang = _ruang;
    return Scaffold(
      appBar: AppBar(title: const Text('Status Publik')),
      body: _galat != null
          ? PesanGalat(_galat!, onCobaLagi: _muat)
          : ruang == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  children: [
                    for (final r in ruang) ...[
                      ListTile(
                        title: Text(r.kode),
                        subtitle: Text(
                          '${r.gedung} · '
                          '${_laporan.where((l) => l.ruang == r.kode && l.status != StatusLaporan.ditutup).length} laporan terbuka',
                        ),
                        trailing: LabelTingkat(r.statusKelayakan.label, tingkat: r.statusKelayakan.index),
                      ),
                      for (final l in _laporan)
                        if (l.ruang == r.kode && l.status != StatusLaporan.ditutup)
                          ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.only(left: 32, right: 16),
                            title: Text(l.judul),
                            trailing: Text('${l.dukungan} dukungan'),
                          ),
                    ],
                  ],
                ),
    );
  }
}
