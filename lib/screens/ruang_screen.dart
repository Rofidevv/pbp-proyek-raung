import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../sesi.dart';
import '../widgets/label_tingkat.dart';
import '../widgets/pesan_galat.dart';
import 'detail_laporan_screen.dart';
import 'form_lapor_screen.dart';
import 'pindai_qr_screen.dart';

class RuangScreen extends StatefulWidget {
  const RuangScreen({super.key});

  @override
  State<RuangScreen> createState() => _RuangScreenState();
}

class _RuangScreenState extends State<RuangScreen> {
  static const _tidakDikenali = 'Ruang tidak dikenali';

  List<Ruang> _ruang = [];
  String? _kode;
  List<Laporan>? _laporan;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muatRuang();
  }

  Future<void> _muatRuang() async {
    setState(() => _galat = null);
    try {
      final ruang = await ambilRuang();
      if (!mounted) return;
      if (ruang.isEmpty) {
        setState(() => _galat = 'Belum ada ruang.');
        return;
      }
      setState(() => _ruang = ruang);
      _buka(_kode ?? ruang.first.kode);
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  Future<void> _buka(String kode) async {
    setState(() {
      _kode = kode;
      _laporan = null;
      _galat = null;
    });
    try {
      final laporan = await ambilLaporanRuang(kode);
      if (!mounted || kode != _kode) return;
      setState(() => _laporan = laporan.where((l) => l.status != StatusLaporan.ditutup).toList());
    } catch (e) {
      if (!mounted || kode != _kode) return;
      setState(() => _galat = e is ApiGagal && e.kode == 404 ? _tidakDikenali : pesanGalat(e));
    }
  }

  Future<void> _pindai() async {
    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const PindaiQrScreen()),
    );
    if (hasil != null && mounted) _buka(hasil.trim());
  }

  void _cobaLagi() {
    if (_galat == _tidakDikenali) {
      _pindai();
    } else if (_ruang.isEmpty) {
      _muatRuang();
    } else {
      _buka(_kode!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aktif = _ruang.where((r) => r.kode == _kode).firstOrNull;
    final laporan = _laporan;
    return Scaffold(
      appBar: AppBar(title: const Text('Pindai QR / Detail Ruang')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Pilih ruang'),
                DropdownButton<String>(
                  value: aktif?.kode,
                  hint: const Text('Pilih'),
                  items: [
                    for (final r in _ruang) DropdownMenuItem(value: r.kode, child: Text(r.kode)),
                  ],
                  onChanged: (k) => _buka(k!),
                ),
                if (hpAndroid)
                  FilledButton.icon(
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Pindai QR'),
                    onPressed: _pindai,
                  ),
              ],
            ),
          ),
          if (aktif != null)
            Card(
              margin: const EdgeInsets.all(16),
              child: ListTile(
                title: Text(aktif.kode),
                subtitle: Text('${aktif.gedung}\n${aktif.jadwalPakai}'),
                isThreeLine: true,
                trailing: LabelTingkat(aktif.statusKelayakan.label, tingkat: aktif.statusKelayakan.index),
              ),
            ),
          Expanded(
            child: _galat != null
                ? PesanGalat(_galat!, onCobaLagi: _cobaLagi)
                : laporan == null
                    ? const Center(child: CircularProgressIndicator())
                    : laporan.isEmpty
                        ? const Center(child: Text('Belum ada laporan terbuka di ruang ini.'))
                        : ListView(
                            children: [
                              for (final l in laporan)
                                ListTile(
                                  title: Text(l.judul),
                                  subtitle: Text('${l.status.label} · ${l.dukungan} dukungan'),
                                  trailing: LabelTingkat(l.urgensi.label, tingkat: l.urgensi.index),
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => DetailLaporanScreen(laporan: l)),
                                    );
                                    if (mounted) _buka(_kode!);
                                  },
                                ),
                            ],
                          ),
          ),
        ],
      ),
      floatingActionButton: hpAndroid && _galat == null && laporan != null
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Lapor baru'),
              onPressed: () async {
                final tersimpan = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => FormLaporScreen(ruang: _kode!)),
                );
                if (tersimpan == true && mounted) _buka(_kode!);
              },
            )
          : null,
    );
  }
}
