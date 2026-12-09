import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'lokal.dart';
import 'models.dart';

const apiBase = String.fromEnvironment('API', defaultValue: 'https://pbp-proyek-raung.onrender.com');

// Diganti MockClient di widget test.
http.Client klien = http.Client();

class ApiGagal implements Exception {
  ApiGagal(this.kode, this.pesan);
  final int kode;
  final String pesan;

  @override
  String toString() => pesan;
}

String pesanGalat(Object e) => e is ApiGagal ? e.pesan : 'Tidak bisa menghubungi server. Periksa koneksi.';

Uri _uri(String path) => Uri.parse('$apiBase$path');

const _jsonHeader = {'content-type': 'application/json'};

dynamic _json(http.Response r) {
  dynamic isi;
  try {
    isi = jsonDecode(utf8.decode(r.bodyBytes));
  } on FormatException {
    isi = null;
  }
  if (r.statusCode >= 400 || isi == null) {
    final detail = isi is Map ? isi['detail'] : null;
    throw ApiGagal(r.statusCode, detail is String ? detail : 'Server menolak permintaan (${r.statusCode})');
  }
  return isi;
}

Future<List<Ruang>> ambilRuang() async =>
    [for (final j in _json(await klien.get(_uri('/ruang')))) Ruang.fromJson(j)];

// Disimpan untuk Daftar saat luring (R-08).
Future<List<Laporan>> ambilLaporan() async {
  final isi = _json(await klien.get(_uri('/laporan')));
  tulisLokal('laporan.json', jsonEncode(isi));
  return [for (final j in isi) Laporan.fromJson(j)];
}

List<Laporan>? laporanTersimpan() {
  final teks = bacaLokal('laporan.json');
  return teks == null ? null : [for (final j in jsonDecode(teks)) Laporan.fromJson(j)];
}

Future<List<Laporan>> ambilLaporanRuang(String kode) async => [
      for (final j in _json(await klien.get(_uri('/ruang/${Uri.encodeComponent(kode)}/laporan'))))
        Laporan.fromJson(j)
    ];

// Server mengirim tindak lanjut terbaru dulu; klien tidak mengurutkan ulang.
(Laporan, List<TindakLanjut>) _detail(dynamic j) =>
    (Laporan.fromJson(j), [for (final t in j['tindak_lanjut']) TindakLanjut.fromJson(t)]);

Future<(Laporan, List<TindakLanjut>)> ambilDetailLaporan(int id) async =>
    _detail(_json(await klien.get(_uri('/laporan/$id'))));

Future<(Laporan, List<TindakLanjut>)> tutupLaporan(int id, String nim) async => _detail(_json(await klien.post(
      _uri('/laporan/$id/tutup'),
      headers: _jsonHeader,
      body: jsonEncode({'nim': nim}),
    )));

Future<Uint8List> ambilFoto(String url) async {
  final r = await klien.get(_uri(url));
  if (r.statusCode != 200) throw ApiGagal(r.statusCode, 'Foto tidak bisa dimuat (${r.statusCode})');
  return r.bodyBytes;
}

Future<Laporan> buatLaporan({
  required String ruang,
  required String judul,
  required String deskripsi,
  required String nim,
}) async =>
    Laporan.fromJson(_json(await klien.post(
      _uri('/laporan'),
      headers: _jsonHeader,
      body: jsonEncode({'ruang': ruang, 'judul': judul, 'deskripsi': deskripsi, 'nim_pelapor': nim}),
    )));

Future<void> unggahFoto(int id, Uint8List data, String tipe) async =>
    _json(await klien.put(_uri('/laporan/$id/foto'), headers: {'content-type': tipe}, body: data));

// PUT mengganti semua kolom; ruang dan urgensi dikirim ulang supaya urgensi dari sarpras tidak kembali ke Sedang.
Future<Laporan> ubahLaporan(Laporan lama, {required String judul, required String deskripsi}) async =>
    Laporan.fromJson(_json(await klien.put(
      _uri('/laporan/${lama.id}'),
      headers: _jsonHeader,
      body: jsonEncode({'ruang': lama.ruang, 'judul': judul, 'deskripsi': deskripsi, 'urgensi': lama.urgensi.label}),
    )));

Future<void> hapusLaporan(int id) async => _json(await klien.delete(_uri('/laporan/$id')));

Future<Laporan> dukung(int id, String nim) async => Laporan.fromJson(_json(await klien.post(
      _uri('/laporan/$id/dukungan'),
      headers: _jsonHeader,
      body: jsonEncode({'nim': nim}),
    )));

// PATCH mewajibkan status, jadi status dan urgensi selalu dikirim berdua.
Future<Laporan> ubahStatus(int id, StatusLaporan status, Urgensi urgensi) async => Laporan.fromJson(_json(await klien.patch(
      _uri('/laporan/$id/status'),
      headers: _jsonHeader,
      body: jsonEncode({'status': status.label, 'urgensi': urgensi.label}),
    )));

Future<TindakLanjut> tambahTindakLanjut(int id, String catatan) async => TindakLanjut.fromJson(_json(await klien.post(
      _uri('/laporan/$id/tindak-lanjut'),
      headers: _jsonHeader,
      body: jsonEncode({'catatan_sarpras': catatan}),
    )));
