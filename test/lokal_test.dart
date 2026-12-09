import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:raung/api.dart';
import 'package:raung/lokal.dart';

Map<String, dynamic> _lap(int id) => {
      'id': id,
      'ruang': 'VL 4A',
      'judul': 'Kran bocor',
      'deskripsi': 'Kran wastafel menetes terus.',
      'foto_url': null,
      'status': 'Menunggu',
      'urgensi': 'Sedang',
      'nim_pelapor': '243401009',
      'dukungan': 0,
      'dibuat_pada': '2026-12-09T09:00:00',
      'diubah_pada': '2026-12-09T09:00:00',
    };

http.Response _balas(Object isi, [int kode = 200]) =>
    http.Response(jsonEncode(isi), kode, headers: {'content-type': 'application/json; charset=utf-8'});

Tertunda _t() => Tertunda(
      id: 1,
      ruang: 'VL 4A',
      judul: 'Kran bocor',
      deskripsi: 'Kran wastafel menetes terus.',
      nim: '243401009',
      tipe: 'image/png',
      foto: Uint8List.fromList([1, 2, 3]),
      galat: 'Tidak bisa menghubungi server. Periksa koneksi.',
    );

void main() {
  late List<String> kiriman;
  late bool daring;
  late bool fotoGagal;
  late List<Map<String, dynamic>> diServer;

  void restart() {
    antrean.value = [];
    muatAntrean();
  }

  setUp(() {
    folderLokal = Directory.systemTemp.createTempSync('laporfas_');
    antrean.value = [];
    kiriman = [];
    daring = true;
    fotoGagal = false;
    diServer = [];
    klien = MockClient((req) async {
      if (!daring) throw http.ClientException('luring');
      final p = req.url.pathSegments;
      kiriman.add('${req.method} ${p.join('/')}');
      if (req.method == 'GET' && p.join('/') == 'ruang/VL 4A/laporan') return _balas(diServer);
      if (req.method == 'POST' && p.join('/') == 'laporan') {
        diServer.add(_lap(30));
        return _balas(_lap(30), 201);
      }
      if (req.method == 'PUT' && p.length == 3 && p[0] == 'laporan' && p[2] == 'foto') {
        return fotoGagal ? _balas({'detail': 'Gagal menyimpan foto'}, 500) : _balas({'ok': true});
      }
      return _balas({'detail': 'tidak ada'}, 404);
    });
  });

  tearDown(() {
    folderLokal!.deleteSync(recursive: true);
    folderLokal = null;
  });

  test('laporan luring tetap di antrean setelah restart, lalu terkirim sekali saat daring', () async {
    tambahAntrean(_t());
    daring = false;
    await kirimAntrean();
    expect(antrean.value, hasLength(1));
    expect(antrean.value.single.galat, 'Tidak bisa menghubungi server. Periksa koneksi.');

    restart();
    expect(antrean.value, hasLength(1));
    expect(antrean.value.single.judul, 'Kran bocor');
    expect(antrean.value.single.foto, [1, 2, 3]);

    daring = true;
    await kirimAntrean();
    expect(antrean.value, isEmpty);
    expect(kiriman, ['GET ruang/VL 4A/laporan', 'POST laporan', 'PUT laporan/30/foto']);
    expect(File('${folderLokal!.path}/foto-1').existsSync(), isFalse);
    restart();
    expect(antrean.value, isEmpty);
  });

  test('foto gagal: percobaan ulang hanya mengunggah foto, tanpa POST kedua', () async {
    fotoGagal = true;
    tambahAntrean(_t());
    await kirimAntrean();
    expect(antrean.value, hasLength(1));
    expect(antrean.value.single.laporanId, 30);
    expect(antrean.value.single.galat, 'Gagal menyimpan foto');

    restart();
    expect(antrean.value.single.laporanId, 30);

    fotoGagal = false;
    await kirimAntrean();
    expect(antrean.value, isEmpty);
    expect(kiriman, ['GET ruang/VL 4A/laporan', 'POST laporan', 'PUT laporan/30/foto', 'PUT laporan/30/foto']);
  });

  test('respons POST hilang: laporan tanpa foto dengan isi sama dipakai ulang', () async {
    diServer = [_lap(31)];
    tambahAntrean(_t());
    await kirimAntrean();
    expect(antrean.value, isEmpty);
    expect(kiriman, ['GET ruang/VL 4A/laporan', 'PUT laporan/31/foto']);
  });

  test('dua putaran bersamaan hanya mengirim sekali', () async {
    tambahAntrean(_t());
    await Future.wait([kirimAntrean(), kirimAntrean()]);
    expect(kiriman.where((k) => k == 'POST laporan'), hasLength(1));
  });
}
