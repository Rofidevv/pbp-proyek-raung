import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'models.dart';
import 'sesi.dart';

// Diisi main() hanya di Android (matriks R-08); null = tanpa berkas lokal. Tes mengisinya dengan folder sementara.
Directory? folderLokal;

File? _berkas(String nama) => folderLokal == null ? null : File('${folderLokal!.path}/$nama');

// IO sinkron: berkas kecil, foto ditulis sekali; widget test berjalan di fake async yang tidak menunggu IO async.
String? bacaLokal(String nama) {
  final f = _berkas(nama);
  return f != null && f.existsSync() ? f.readAsStringSync() : null;
}

void tulisLokal(String nama, String isi) => _berkas(nama)?.writeAsStringSync(isi);

class Tertunda {
  Tertunda({
    required this.id,
    required this.ruang,
    required this.judul,
    required this.deskripsi,
    required this.nim,
    required this.tipe,
    required this.foto,
    this.laporanId,
    this.galat,
  });

  factory Tertunda.fromJson(Map<String, dynamic> j, Uint8List foto) => Tertunda(
        id: j['id'],
        ruang: j['ruang'],
        judul: j['judul'],
        deskripsi: j['deskripsi'],
        nim: j['nim'],
        tipe: j['tipe'],
        foto: foto,
        laporanId: j['laporan_id'],
        galat: j['galat'],
      );

  final int id;
  final String ruang, judul, deskripsi, nim, tipe;
  final Uint8List foto;

  /// Terisi setelah POST /laporan berhasil, supaya percobaan berikutnya hanya mengunggah foto.
  int? laporanId;
  String? galat;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ruang': ruang,
        'judul': judul,
        'deskripsi': deskripsi,
        'nim': nim,
        'tipe': tipe,
        'laporan_id': laporanId,
        'galat': galat,
      };
}

final antrean = ValueNotifier<List<Tertunda>>([]);

// Selalu list baru supaya listener terpanggil dan iterasi kirimAntrean aman.
void _simpanAntrean(List<Tertunda> isi) {
  antrean.value = isi;
  tulisLokal('antrean.json', jsonEncode(isi));
}

void muatAntrean() {
  final teks = bacaLokal('antrean.json');
  if (teks == null) return;
  // Foto ditulis sebelum JSON dan dihapus sesudahnya, jadi berkasnya selalu ada.
  antrean.value = [
    for (final j in jsonDecode(teks)) Tertunda.fromJson(j, _berkas('foto-${j['id']}')!.readAsBytesSync()),
  ];
}

void tambahAntrean(Tertunda t) {
  _berkas('foto-${t.id}')?.writeAsBytesSync(t.foto);
  _simpanAntrean([...antrean.value, t]);
}

/// Satu-satunya jalur kirim, dipakai Form dan antrean. Mengembalikan laporan bila POST terjadi di panggilan ini.
Future<Laporan?> kirimTertunda(Tertunda t) async {
  Laporan? baru;
  if (t.laporanId == null) {
    baru = await buatLaporan(ruang: t.ruang, judul: t.judul, deskripsi: t.deskripsi, nim: t.nim);
    t.laporanId = baru.id;
  }
  await unggahFoto(t.laporanId!, t.foto, t.tipe);
  return baru;
}

// Respons POST bisa hilang setelah server menyimpan; laporan tanpa foto berisi sama dianggap milik t supaya tidak dibuat dua kali.
Future<int?> _kembar(Tertunda t) async {
  final dipakai = {for (final x in antrean.value) x.laporanId};
  for (final l in await ambilLaporanRuang(t.ruang)) {
    if (l.fotoUrl == null &&
        l.nimPelapor == t.nim &&
        l.judul == t.judul &&
        l.deskripsi == t.deskripsi &&
        !dipakai.contains(l.id)) {
      return l.id;
    }
  }
  return null;
}

var _sedangKirim = false;

// Dipanggil timer 5 detik dari main(); satu putaran sekaligus supaya permintaan lambat tidak menghasilkan POST ganda.
Future<void> kirimAntrean() async {
  if (_sedangKirim || antrean.value.isEmpty) return;
  _sedangKirim = true;
  try {
    for (final t in antrean.value) {
      try {
        t.laporanId ??= await _kembar(t);
        await kirimTertunda(t);
        _simpanAntrean([for (final x in antrean.value) if (x != t) x]);
        _berkas('foto-${t.id}')?.deleteSync();
        laporanBerubah.value++;
      } catch (e) {
        t.galat = pesanGalat(e);
        _simpanAntrean([...antrean.value]);
      }
    }
  } finally {
    _sedangKirim = false;
  }
}
