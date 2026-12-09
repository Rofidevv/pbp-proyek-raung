import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../sesi.dart';
import '../widgets/baris_laporan.dart';
import '../widgets/pelat_ruang.dart';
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
    laporanBerubah.addListener(_segarkan);
  }

  @override
  void dispose() {
    laporanBerubah.removeListener(_segarkan);
    super.dispose();
  }

  void _segarkan() {
    if (_kode != null) _buka(_kode!);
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

  // Kode QR yang tidak dikenali tidak mengganti ruang aktif.
  void _pilih(String kode) {
    if (_ruang.any((r) => r.kode == kode)) ruangAktif.value = kode;
    _buka(kode);
  }

  Future<void> _pindai() async {
    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const PindaiQrScreen()),
    );
    if (hasil != null && mounted) _pilih(hasil.trim());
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

  Ruang? get _aktif => _ruang.where((r) => r.kode == _kode).firstOrNull;

  Future<void> _laporBaru() async {
    final baru = await Navigator.push<Laporan>(
      context,
      MaterialPageRoute(builder: (_) => FormLaporScreen(ruang: _aktif!)),
    );
    // Dari respons POST; GET ulang daftar memakan ±1 s dari batas 5 s (#2).
    if (baru == null || !mounted || baru.ruang != _kode) return;
    setState(() => _laporan = [baru, ...?_laporan]);
  }

  Widget _bagianLaporan(List<Laporan>? laporan) {
    if (_galat != null) return PesanGalat(_galat!, onCobaLagi: _cobaLagi);
    if (laporan == null) return const Center(child: FCircularProgress());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text('Laporan terbuka', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            FBadge(variant: FBadgeVariant.secondary, child: Text('${laporan.length}')),
          ],
        ),
        const SizedBox(height: 12),
        if (laporan.isEmpty)
          Center(
            child: Column(
              children: [
                Icon(FLucideIcons.circleCheck, size: 32, color: context.theme.colors.mutedForeground),
                const SizedBox(height: 12),
                const Text('Belum ada laporan terbuka di ruang ini.'),
              ],
            ),
          )
        else
          FTileGroup(
            children: [
              for (final l in laporan)
                barisLaporan(
                  l,
                  tampilRuang: false,
                  onPress: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => DetailLaporanScreen(laporan: l)),
                    );
                    if (mounted) _buka(_kode!);
                  },
                ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final aktif = _aktif;
    final laporan = _laporan;
    final fab = hpAndroid && _galat == null && laporan != null;
    final chip = [
      for (final r in _ruang)
        // Semantics, bukan FButton.selected: state selected mencerahkan primary sampai kontras 4.38.
        Semantics(
          selected: r.kode == _kode,
          child: FButton(
            variant: r.kode == _kode ? FButtonVariant.primary : FButtonVariant.secondary,
            mainAxisSize: MainAxisSize.min,
            onPress: () => _pilih(r.kode),
            child: Text(r.kode),
          ),
        ),
    ];
    final pelat = aktif != null && _galat == null ? PelatRuang(aktif, bawah: jadwalRuang(aktif)) : null;
    final isi = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 360,
                child: ListView(
                  children: [
                    Wrap(spacing: 8, runSpacing: 8, children: chip),
                    const SizedBox(height: 16),
                    ?pelat,
                  ],
                ),
              ),
              const SizedBox(width: 32),
              Expanded(child: ListView(children: [_bagianLaporan(laporan)])),
            ],
          );
        }
        return ListView(
          padding: EdgeInsets.only(bottom: fab ? 72 : 0),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (i, c) in chip.indexed) ...[if (i > 0) const SizedBox(width: 8), c],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (pelat != null) ...[pelat, const SizedBox(height: 24)],
            _bagianLaporan(laporan),
          ],
        );
      },
    );
    return FScaffold(
      header: FHeader(
        title: const Text('Ruang'),
        suffixes: [
          if (hpAndroid)
            FHeaderAction(icon: const Icon(FLucideIcons.scan), semanticsLabel: 'Pindai QR', onPress: _pindai),
        ],
      ),
      child: Stack(
        children: [
          isi,
          if (fab)
            Positioned(
              right: 0,
              bottom: 0,
              child: FButton(
                mainAxisSize: MainAxisSize.min,
                prefix: const Icon(FLucideIcons.plus),
                onPress: _laporBaru,
                child: const Text('Lapor baru'),
              ),
            ),
        ],
      ),
    );
  }
}
