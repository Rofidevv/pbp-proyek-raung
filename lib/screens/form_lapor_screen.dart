import 'dart:typed_data';

import 'package:forui/forui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../models.dart';
import '../sesi.dart';
import '../widgets/pelat_ruang.dart';

class FormLaporScreen extends StatefulWidget {
  const FormLaporScreen({super.key, required this.ruang});

  final Ruang ruang;

  @override
  State<FormLaporScreen> createState() => _FormLaporScreenState();
}

class _FormLaporScreenState extends State<FormLaporScreen> {
  static const _fotoMaks = 5 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _deskripsi = TextEditingController();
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

  Future<void> _simpan() async {
    final valid = _formKey.currentState!.validate();
    if (_foto == null) setState(() => _galatFoto = 'Foto wajib dipilih');
    if (!valid || _foto == null) return;
    final nim = await mintaNim(context);
    if (nim == null || !mounted) return;
    setState(() => _mengirim = true);
    try {
      final lap = await buatLaporan(
        ruang: widget.ruang.kode,
        judul: _judul.text.trim(),
        deskripsi: _deskripsi.text.trim(),
        nim: nim,
      );
      try {
        final foto = _foto!;
        final tipe = foto.mimeType ?? (foto.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');
        await unggahFoto(lap.id, _bytes!, tipe);
      } catch (_) {
        // Laporan tanpa foto tidak boleh tertinggal.
        await hapusLaporan(lap.id);
        rethrow;
      }
      if (!mounted) return;
      showFToast(context: context, title: const Text('Laporan tersimpan.'));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showFToast(context: context, title: Text(pesanGalat(e)));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const jarak = SizedBox(height: 16);
    return FScaffold(
      header: FHeader.nested(
        title: const Text('Form Lapor'),
        prefixes: [FHeaderAction.back(semanticsLabel: 'Kembali', onPress: () => Navigator.pop(context))],
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            PelatRuang(widget.ruang, kecil: true),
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
            if (_bytes != null) ...[
              jarak,
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(_bytes!, height: 160, width: double.infinity, fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
              Text('Foto: ${_foto!.name} (${(_ukuran! / 1048576).toStringAsFixed(1)} MB)'),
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
