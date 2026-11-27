import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../sesi.dart';

class FormLaporScreen extends StatefulWidget {
  const FormLaporScreen({super.key, required this.ruang});

  final String ruang;

  @override
  State<FormLaporScreen> createState() => _FormLaporScreenState();
}

class _FormLaporScreenState extends State<FormLaporScreen> {
  static const _fotoMaks = 5 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _deskripsi = TextEditingController();
  XFile? _foto;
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
    if (!mounted) return;
    setState(() {
      if (ukuran > _fotoMaks) {
        _galatFoto = 'Ukuran foto maksimal 5 MB';
      } else {
        _foto = f;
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
    final messenger = ScaffoldMessenger.of(context);
    try {
      final lap = await buatLaporan(
        ruang: widget.ruang,
        judul: _judul.text.trim(),
        deskripsi: _deskripsi.text.trim(),
        nim: nim,
      );
      try {
        final foto = _foto!;
        final tipe = foto.mimeType ?? (foto.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg');
        await unggahFoto(lap.id, await foto.readAsBytes(), tipe);
      } catch (_) {
        // Laporan tanpa foto tidak boleh tertinggal.
        await hapusLaporan(lap.id);
        rethrow;
      }
      messenger.showSnackBar(const SnackBar(content: Text('Laporan tersimpan.')));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(pesanGalat(e))));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Form Lapor')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              initialValue: widget.ruang,
              readOnly: true,
              decoration: const InputDecoration(labelText: 'Ruang'),
            ),
            TextFormField(
              controller: _judul,
              maxLength: 120,
              decoration: const InputDecoration(labelText: 'Judul'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Judul wajib diisi' : null,
            ),
            TextFormField(
              controller: _deskripsi,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
              maxLines: 4,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Deskripsi wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Kamera'),
                  onPressed: _mengirim ? null : () => _pilihFoto(ImageSource.camera),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galeri'),
                  onPressed: _mengirim ? null : () => _pilihFoto(ImageSource.gallery),
                ),
              ],
            ),
            if (_foto != null)
              Text('Foto: ${_foto!.name} (${(_ukuran! / 1048576).toStringAsFixed(1)} MB)'),
            if (_galatFoto != null)
              Text(_galatFoto!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _mengirim ? null : _simpan,
              child: Text(_mengirim ? 'Menyimpan…' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
