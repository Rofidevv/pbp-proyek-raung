import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'lokal.dart';

// Kamera, foto, dan dukungan hanya di Android (lihat docs/matriks-fitur-platform.md).
bool get hpAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

// Urgensi final, status, dan tindak lanjut sarpras hanya di aplikasi desktop (matriks R-10).
bool get desktop =>
    !kIsWeb && const {TargetPlatform.windows, TargetPlatform.linux, TargetPlatform.macOS}.contains(defaultTargetPlatform);

// Disimpan ke berkas lokal (R-08); main() memuatnya.
String? nimSaya;

final didukungSaya = <int>{};

// Dinaikkan Detail setelah laporan ditutup, diubah, atau dihapus; tab Ruang dan Daftar (IndexedStack, tidak dimuat ulang saat pindah tab) mendengarnya.
final laporanBerubah = ValueNotifier(0);

// Ruang aktif hasil pindai QR atau chip di layar Ruang; null = semua ruang. Daftar menyaring dengannya (R-06).
final ruangAktif = ValueNotifier<String?>(null);

Future<String?> mintaNim(BuildContext context) async {
  if (nimSaya != null) return nimSaya;
  final formKey = GlobalKey<FormState>();
  var isi = '';
  final nim = await showFDialog<String>(
    context: context,
    builder: (context, style, animation) => FDialog(
      style: style,
      animation: animation,
      builder: (context, style) => Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('NIM kamu', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              FTextFormField(
                label: const Text('NIM'),
                keyboardType: TextInputType.number,
                autofocus: true,
                control: FTextFieldControl.managed(onChange: (v) => isi = v.text.trim()),
                validator: (v) => RegExp(r'^\d{9}$').hasMatch(v?.trim() ?? '') ? null : 'NIM harus 9 angka',
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FButton(
                    variant: FButtonVariant.ghost,
                    mainAxisSize: MainAxisSize.min,
                    onPress: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 8),
                  FButton(
                    mainAxisSize: MainAxisSize.min,
                    onPress: () {
                      if (formKey.currentState!.validate()) Navigator.pop(context, isi);
                    },
                    child: const Text('Lanjut'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (nim != null) tulisLokal('nim.txt', nim);
  return nimSaya = nim ?? nimSaya;
}
