import 'dart:typed_data';

import 'package:forui/forui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../lokal.dart';
import '../models.dart';
import '../sesi.dart';
import '../widgets/pelat_ruang.dart';

String _tipeFoto(XFile f) => f.mimeType ?? (f.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');

class FormLaporScreen extends StatefulWidget {
  const FormLaporScreen({super.key, required Ruang this.ruang}) : laporan = null, fotoLama = null;

  const FormLaporScreen.ubah({super.key, required Laporan this.laporan, this.fotoLama}) : ruang = null;

  final Ruang? ruang;

  /// Terisi pada mode ubah.
  final Laporan? laporan;
  final Uint8List? fotoLama;

  @override
  State<FormLaporScreen> createState() => _FormLaporScreenState();
}

class _FormLaporScreenState extends State<FormLaporScreen> {
  static const _fotoMaks = 5 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: widget.laporan?.judul);
  late final _deskripsi = TextEditingController(text: widget.laporan?.deskripsi);
  XFile? _foto;
  Uint8List? _bytes;
  int? _ukuran;
  String? _galatFoto;
  bool _mengirim = false;

  @override
  void dispose() {
    _judul.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto(ImageSource sumber) async {
    // Foto kamera diperkecil supaya tersimpan ≤ 5 detik (#2); galeri tetap asli agar batas 5 MB berlaku pada file asli.
    final kamera = sumber == ImageSource.camera;
    final f = await ImagePicker().pickImage(
      source: sumber,
      maxWidth: kamera ? 1600 : null,
      imageQuality: kamera ? 80 : null,
    );
    if (f == null) return;
    final ukuran = await f.length();
    final bytes = ukuran > _fotoMaks ? null : await f.readAsBytes();
    if (!mounted) return;
    setState(() {
      if (bytes == null) {
        _galatFoto = 'Ukuran foto maksimal 5 MB';
      } else {
        _foto = f;
        _bytes = bytes;
        _ukuran = ukuran;
        _galatFoto = null;
      }
    });
  }

  Future<void> _simpanUbahan(Laporan lama) async {
    setState(() => _mengirim = true);
    try {
      await ubahLaporan(lama, judul: _judul.text.trim(), deskripsi: _deskripsi.text.trim());
      final foto = _foto;
      if (foto != null) await unggahFoto(lama.id, _bytes!, _tipeFoto(foto));
      if (!mounted) return;
      showFToast(context: context, title: const Text('Perubahan tersimpan.'));
      Navigator.pop(context, foto != null);
    } catch (e) {
      if (mounted) showFToast(context: context, title: Text(pesanGalat(e)));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _simpan() async {
    final lama = widget.laporan;
    final valid = _formKey.currentState!.validate();
    final butuhFoto = lama == null && _foto == null;
    if (butuhFoto) setState(() => _galatFoto = 'Foto wajib dipilih');
    if (!valid || butuhFoto) return;
    if (lama != null) return _simpanUbahan(lama);
    final nim = await mintaNim(context);
    if (nim == null || !mounted) return;
    setState(() => _mengirim = true);
    final t = Tertunda(
      id: DateTime.now().microsecondsSinceEpoch,
      ruang: widget.ruang!.kode,
      judul: _judul.text.trim(),
      deskripsi: _deskripsi.text.trim(),
      nim: nim,
      tipe: _tipeFoto(_foto!),
      foto: _bytes!,
    );
    try {
      final lap = await kirimTertunda(t);
      if (!mounted) return;
      showFToast(context: context, title: const Text('Laporan tersimpan.'));
      Navigator.pop(context, lap);
    } catch (e) {
      // Ditolak server sebelum laporan dibuat: tetap di form supaya isinya bisa diperbaiki.
      if (e is ApiGagal && t.laporanId == null) {
        if (mounted) showFToast(context: context, title: Text(e.pesan));
        return;
      }
      t.galat = pesanGalat(e);
      tambahAntrean(t);
      if (mounted) {
        showFToast(context: context, title: const Text('Laporan masuk antrean Menunggu dikirim.'));
        Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const jarak = SizedBox(height: 16);
    return FScaffold(
      header: FHeader.nested(
        title: Text(widget.laporan == null ? 'Form Lapor' : 'Ubah Laporan'),
        prefixes: [FHeaderAction.back(semanticsLabel: 'Kembali', onPress: () => Navigator.pop(context))],
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            if (widget.ruang case final ruang?)
              PelatRuang(ruang, kecil: true)
            else
              Align(
                alignment: Alignment.centerLeft,
                child: FBadge(variant: FBadgeVariant.secondary, child: Text(widget.laporan!.ruang)),
              ),
            jarak,
            FTextFormField(
              label: const Text('Judul'),
              control: FTextFieldControl.managed(controller: _judul),
              maxLength: 120,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
            ),
            jarak,
            FTextFormField(
              label: const Text('Deskripsi'),
              control: FTextFieldControl.managed(controller: _deskripsi),
              minLines: 4,
              maxLines: 4,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Deskripsi wajib diisi' : null,
            ),
            jarak,
            Row(
              children: [
                Expanded(
                  child: FButton(
                    variant: FButtonVariant.outline,
                    prefix: const Icon(FLucideIcons.camera),
                    onPress: _mengirim ? null : () => _pilihFoto(ImageSource.camera),
                    child: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FButton(
                    variant: FButtonVariant.outline,
                    prefix: const Icon(FLucideIcons.image),
                    onPress: _mengirim ? null : () => _pilihFoto(ImageSource.gallery),
                    child: const Text('Galeri'),
                  ),
                ),
              ],
            ),
            if ((_bytes ?? widget.fotoLama) case final pratinjau?) ...[
              jarak,
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(pratinjau, height: 160, width: double.infinity, fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
              Text(_foto == null ? 'Foto saat ini' : 'Foto: ${_foto!.name} (${(_ukuran! / 1048576).toStringAsFixed(1)} MB)'),
            ],
            if (_galatFoto != null) ...[
              jarak,
              Text(_galatFoto!, style: TextStyle(color: context.theme.colors.error)),
            ],
            jarak,
            FButton(
              onPress: _mengirim ? null : _simpan,
              child: Text(_mengirim ? 'Menyimpan…' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
