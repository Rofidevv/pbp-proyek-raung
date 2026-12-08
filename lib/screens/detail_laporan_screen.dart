import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../sesi.dart';
import '../widgets/label_tingkat.dart';
import '../widgets/pesan_galat.dart';
import '../widgets/pilihan.dart';
import 'form_lapor_screen.dart';

/// Isi detail tanpa Scaffold; dipakai di panel kanan Daftar dan di halaman push.
class DetailLaporan extends StatefulWidget {
  const DetailLaporan({super.key, required this.laporan, this.onDihapus, this.onDiubahSarpras});

  final Laporan laporan;

  /// Halaman push menutup diri; panel Daftar tidak mengisinya karena Daftar mendengar laporanBerubah.
  final VoidCallback? onDihapus;

  /// Diisi Dasbor Sarpras di desktop: menampilkan urgensi final, status, dan form tindak lanjut, lalu menerima laporan hasil PATCH.
  final ValueChanged<Laporan>? onDiubahSarpras;

  @override
  State<DetailLaporan> createState() => _DetailLaporanState();
}

class _DetailLaporanState extends State<DetailLaporan> {
  late Laporan _laporan = widget.laporan;
  bool _mengirim = false;
  final _formTindakLanjut = GlobalKey<FormState>();
  final _catatan = TextEditingController();

  bool get _sudah => didukungSaya.contains(_laporan.id) || _laporan.nimPelapor == nimSaya;

  List<TindakLanjut>? _riwayat;
  String? _galatRiwayat;
  Uint8List? _foto;
  String? _galatFoto;

  @override
  void initState() {
    super.initState();
    _muatRiwayat();
    _muatFoto();
  }

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _muatRiwayat() async {
    setState(() => _galatRiwayat = null);
    try {
      final (laporan, riwayat) = await ambilDetailLaporan(_laporan.id);
      if (mounted) {
        setState(() {
          _laporan = laporan;
          _riwayat = riwayat;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _galatRiwayat = pesanGalat(e));
    }
  }

  Future<void> _muatFoto() async {
    final url = widget.laporan.fotoUrl;
    if (url == null) return;
    setState(() => _galatFoto = null);
    try {
      final foto = await ambilFoto(url);
      if (mounted) setState(() => _foto = foto);
    } catch (e) {
      if (mounted) setState(() => _galatFoto = pesanGalat(e));
    }
  }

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

  bool get _milikSaya => _laporan.nimPelapor == nimSaya;

  bool get _bisaDiubah => _milikSaya && _laporan.status == StatusLaporan.menunggu;

  Future<void> _ubah() async {
    final fotoDiganti = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormLaporScreen.ubah(laporan: _laporan, fotoLama: _foto)),
    );
    if (!mounted) return;
    // Selalu muat ulang: PUT bisa sudah tersimpan walau form ditutup setelah unggah foto gagal.
    _muatRiwayat();
    if (fotoDiganti == true) _muatFoto();
    laporanBerubah.value++;
  }

  Future<void> _hapus() async {
    final yakin = await _yakin(
      context,
      judul: 'Hapus laporan ini?',
      isi: '"${_laporan.judul}" beserta fotonya akan dihapus dan tidak bisa dikembalikan.',
      aksi: 'Hapus',
      destruktif: true,
    );
    if (!yakin || !mounted) return;
    setState(() => _mengirim = true);
    try {
      await hapusLaporan(_laporan.id);
      laporanBerubah.value++;
      if (!mounted) return;
      showFToast(context: context, title: const Text('Laporan dihapus.'));
      widget.onDihapus?.call();
    } catch (e) {
      if (!mounted) return;
      showFToast(context: context, title: Text(pesanGalat(e)));
      // 409: status sudah bukan Menunggu; muat ulang supaya tombol hilang.
      if (e is ApiGagal && e.kode == 409) _muatRiwayat();
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _tutup() async {
    final yakin = await _yakin(
      context,
      judul: 'Tutup laporan ini?',
      isi: 'Tutup kalau perbaikannya sudah kamu periksa. Laporan yang sudah ditutup tidak bisa kamu buka lagi.',
      aksi: 'Tutup',
      destruktif: false,
    );
    if (!yakin || !mounted) return;
    setState(() => _mengirim = true);
    try {
      final (laporan, riwayat) = await tutupLaporan(_laporan.id, nimSaya!);
      laporanBerubah.value++;
      if (!mounted) return;
      setState(() {
        _laporan = laporan;
        _riwayat = riwayat;
      });
      showFToast(context: context, title: const Text('Laporan ditutup.'));
    } catch (e) {
      if (!mounted) return;
      showFToast(context: context, title: Text(pesanGalat(e)));
      // 409: sarpras mengubah status lebih dulu; muat ulang supaya tombol mengikuti status terbaru.
      if (e is ApiGagal && e.kode == 409) _muatRiwayat();
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _ubahSarpras(StatusLaporan status, Urgensi urgensi) async {
    final lama = _laporan;
    if (status == lama.status && urgensi == lama.urgensi) return;
    if (status == StatusLaporan.selesai) {
      final yakin = await _yakin(
        context,
        judul: 'Tandai selesai?',
        isi: 'Laporan keluar dari antrean dan muncul di Kabar pelapor untuk diperiksa.',
        aksi: 'Selesai',
        destruktif: false,
      );
      if (!yakin || !mounted) return;
    }
    setState(() => _mengirim = true);
    try {
      final baru = await ubahStatus(lama.id, status, urgensi);
      widget.onDiubahSarpras!(baru);
      laporanBerubah.value++;
      if (!mounted) return;
      setState(() => _laporan = baru);
      showFToast(
        context: context,
        title: Text(status != lama.status
            ? 'Status diubah menjadi ${status.label}.'
            : 'Urgensi final diubah menjadi ${urgensi.label}.'),
      );
    } catch (e) {
      if (mounted) showFToast(context: context, title: Text(pesanGalat(e)));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _simpanTindakLanjut() async {
    if (!_formTindakLanjut.currentState!.validate()) return;
    setState(() => _mengirim = true);
    try {
      final tl = await tambahTindakLanjut(_laporan.id, _catatan.text.trim());
      if (!mounted) return;
      _catatan.clear();
      setState(() => _riwayat = [tl, ...?_riwayat]);
      showFToast(context: context, title: const Text('Tindak lanjut tersimpan.'));
    } catch (e) {
      if (mounted) showFToast(context: context, title: Text(pesanGalat(e)));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Widget _fotoLaporan() {
    final c = context.theme.colors;
    Widget kotak(Widget isi) => ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(height: 220, width: double.infinity, child: isi),
        );
    if (widget.laporan.fotoUrl == null) {
      return Text('Laporan ini tidak punya foto.', style: TextStyle(color: c.mutedForeground));
    }
    if (_galatFoto != null) {
      return kotak(ColoredBox(color: c.muted, child: PesanGalat(_galatFoto!, onCobaLagi: _muatFoto)));
    }
    final foto = _foto;
    if (foto == null) {
      return kotak(ColoredBox(color: c.muted, child: const Center(child: FCircularProgress())));
    }
    return FTappable.static(
      focusedOutlineStyle: FFocusedOutlineStyleDelta.delta(borderRadius: BorderRadius.circular(12)),
      semanticsLabel: 'Buka foto penuh',
      onPress: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FotoPenuh(foto))),
      child: kotak(Image.memory(
        foto,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Center(child: Text('Foto tidak bisa ditampilkan.')),
      )),
    );
  }

  List<Widget> _riwayatTindakLanjut() {
    final redup = context.theme.colors.mutedForeground;
    if (_galatRiwayat != null) return [PesanGalat(_galatRiwayat!, onCobaLagi: _muatRiwayat)];
    final riwayat = _riwayat;
    if (riwayat == null) {
      return const [Padding(padding: EdgeInsets.all(16), child: Center(child: FCircularProgress()))];
    }
    if (riwayat.isEmpty) return [Text('Belum ada tindak lanjut', style: TextStyle(color: redup))];
    return [
      for (final t in riwayat)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${tanggal(t.dibuatPada)} · ${t.ditutupOlehPelapor ? 'Pelapor' : 'Sarpras'}',
                style: TextStyle(color: redup, fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(t.catatanSarpras, style: const TextStyle(height: 1.5)),
            ],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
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
        baris('Dibuat', Text(tanggal(_laporan.dibuatPada))),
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
            Flexible(child: Text('orang mengalami ini', style: TextStyle(color: redup))),
          ],
        ),
        if (hpAndroid) ...[
          const SizedBox(height: 12),
          FButton(
            variant: FButtonVariant.secondary,
            onPress: _sudah || _mengirim ? null : _dukung,
            child: Text(_sudah ? 'Sudah didukung' : 'Saya juga mengalami'),
          ),
          if (_bisaDiubah) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FButton(
                    variant: FButtonVariant.outline,
                    onPress: _mengirim ? null : _ubah,
                    child: const Text('Ubah'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FButton(
                    variant: FButtonVariant.destructive,
                    onPress: _mengirim ? null : _hapus,
                    child: const Text('Hapus'),
                  ),
                ),
              ],
            ),
          ],
          if (_milikSaya &&
              (_laporan.status == StatusLaporan.selesai || _laporan.status == StatusLaporan.ditutup)) ...[
            const SizedBox(height: 8),
            FButton(
              onPress: _laporan.status == StatusLaporan.selesai && !_mengirim ? _tutup : null,
              child: Text(_laporan.status == StatusLaporan.ditutup ? 'Sudah ditutup' : 'Tutup laporan'),
            ),
          ],
        ],
        if (widget.onDiubahSarpras != null) ...[
          const SizedBox(height: 16),
          Text('Urgensi final', style: TextStyle(color: redup)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final u in Urgensi.values.reversed)
                pilihan(u.label,
                    terpilih: _laporan.urgensi == u, onPress: _mengirim ? null : () => _ubahSarpras(_laporan.status, u)),
            ],
          ),
          const SizedBox(height: 12),
          Text('Status', style: TextStyle(color: redup)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in const [StatusLaporan.menunggu, StatusLaporan.diproses, StatusLaporan.selesai])
                pilihan(s.label,
                    terpilih: _laporan.status == s, onPress: _mengirim ? null : () => _ubahSarpras(s, _laporan.urgensi)),
            ],
          ),
        ],
        const SizedBox(height: 16),
        _fotoLaporan(),
        const SizedBox(height: 16),
        Text(_laporan.deskripsi, style: const TextStyle(height: 1.6)),
        const SizedBox(height: 24),
        const Text('Tindak lanjut', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (widget.onDiubahSarpras != null) ...[
          Form(
            key: _formTindakLanjut,
            child: FTextFormField(
              label: const Text('Catatan tindak lanjut'),
              control: FTextFieldControl.managed(controller: _catatan),
              minLines: 3,
              maxLines: 3,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Catatan tindak lanjut wajib diisi' : null,
            ),
          ),
          const SizedBox(height: 8),
          FButton(onPress: _mengirim ? null : _simpanTindakLanjut, child: const Text('Simpan catatan')),
          const SizedBox(height: 16),
        ],
        ..._riwayatTindakLanjut(),
      ],
    );
  }
}

/// Escape ikut menutup karena sarpras membuka foto dari desktop.
class _FotoPenuh extends StatelessWidget {
  const _FotoPenuh(this.foto);

  final Uint8List foto;

  @override
  Widget build(BuildContext context) {
    void tutup() => Navigator.pop(context);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): tutup},
      child: Focus(
        autofocus: true,
        child: FScaffold(
          header: FHeader.nested(
            title: const Text('Foto Laporan'),
            prefixes: [FHeaderAction.back(semanticsLabel: 'Kembali', onPress: tutup)],
          ),
          child: InteractiveViewer(
            maxScale: 4,
            child: Center(
              child: Image.memory(
                foto,
                semanticLabel: 'Foto laporan',
                errorBuilder: (_, _, _) => const Text('Foto tidak bisa ditampilkan.'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String tanggal(DateTime d) => '${d.day}/${d.month}/${d.year}';

Future<bool> _yakin(
  BuildContext context, {
  required String judul,
  required String isi,
  required String aksi,
  required bool destruktif,
}) async =>
    await showFDialog<bool>(
      context: context,
      builder: (context, style, animation) => FDialog(
        style: style,
        animation: animation,
        builder: (context, style) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(judul, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(isi),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FButton(
                    variant: FButtonVariant.ghost,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () => Navigator.pop(context, false),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FButton(
                    variant: destruktif ? FButtonVariant.destructive : FButtonVariant.primary,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () => Navigator.pop(context, true),
                    child: Text(aksi),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ) ??
    false;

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
  const DetailLaporanScreen({super.key, required this.laporan, this.onDiubahSarpras});

  final Laporan laporan;
  final ValueChanged<Laporan>? onDiubahSarpras;

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      header: FHeader.nested(
        title: const Text('Detail Laporan'),
        prefixes: [FHeaderAction.back(semanticsLabel: 'Kembali', onPress: () => Navigator.pop(context))],
      ),
      child: DetailLaporan(laporan: laporan, onDihapus: () => Navigator.pop(context), onDiubahSarpras: onDiubahSarpras),
    );
  }
}
