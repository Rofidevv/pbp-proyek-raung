import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Kamera, foto, dan dukungan hanya di Android (lihat docs/matriks-fitur-platform.md).
bool get hpAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

// shortcut: NIM hanya diingat selama aplikasi terbuka; simpan ke penyimpanan lokal di R-08
String? nimSaya;

final didukungSaya = <int>{};

Future<String?> mintaNim(BuildContext context) async {
  if (nimSaya != null) return nimSaya;
  final formKey = GlobalKey<FormState>();
  var isi = '';
  final nim = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('NIM kamu'),
      content: Form(
        key: formKey,
        child: TextFormField(
          onChanged: (v) => isi = v.trim(),
          decoration: const InputDecoration(labelText: 'NIM'),
          keyboardType: TextInputType.number,
          autofocus: true,
          validator: (v) => RegExp(r'^\d{9}$').hasMatch(v?.trim() ?? '') ? null : 'NIM harus 9 angka',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) Navigator.pop(context, isi);
          },
          child: const Text('Lanjut'),
        ),
      ],
    ),
  );
  return nimSaya = nim ?? nimSaya;
}
