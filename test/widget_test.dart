import 'dart:convert';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:raung/api.dart';
import 'package:raung/main.dart';
import 'package:raung/sesi.dart';

const _ruang = [
  {'kode': 'VL 4A', 'gedung': 'Gedung V', 'jadwal_pakai': 'Senin 08.00-09.40', 'status_kelayakan': 'ada_laporan_terbuka'},
  {'kode': 'VL 4C', 'gedung': 'Gedung V', 'jadwal_pakai': 'Kamis 07.00-09.30', 'status_kelayakan': 'tidak_layak'},
];

Map<String, dynamic> _lap(int id, String ruang, String judul, String deskripsi, String status, String urgensi, int dukungan) => {
      'id': id,
      'ruang': ruang,
      'judul': judul,
      'deskripsi': deskripsi,
      'foto_url': null,
      'status': status,
      'urgensi': urgensi,
      'nim_pelapor': '243401009',
      'dukungan': dukungan,
      'dibuat_pada': '2026-11-20T09:15:00',
    };

final _laporan = [
  _lap(12, 'VL 4A', 'LCD proyektor tidak bisa dimatikan', 'Tombol power tidak merespons sejak kuliah pertama.', 'Menunggu', 'Mendesak', 7),
  _lap(15, 'VL 4C', 'Lampu depan mati', 'Dua lampu dekat papan tulis mati.', 'Menunggu', 'Mendesak', 5),
  _lap(11, 'VL 4A', 'Stop kontak longgar', 'Colokan di meja dosen mudah lepas.', 'Ditutup', 'Rendah', 2),
];

Future<http.Response> _server(http.Request req) async {
  http.Response balas(Object isi, [int kode = 200]) =>
      http.Response(jsonEncode(isi), kode, headers: {'content-type': 'application/json; charset=utf-8'});
  final p = req.url.pathSegments;
  if (req.method == 'GET' && p.length == 1 && p[0] == 'ruang') return balas(_ruang);
  if (req.method == 'GET' && p.length == 1 && p[0] == 'laporan') return balas(_laporan);
  if (req.method == 'GET' && p.length == 3 && p[0] == 'ruang' && p[2] == 'laporan') {
    return balas([for (final l in _laporan) if (l['ruang'] == p[1]) l]);
  }
  if (req.method == 'POST' && p.length == 3 && p[0] == 'laporan' && p[2] == 'dukungan') {
    if (jsonDecode(req.body)['nim'] == '243401009') {
      return balas({'detail': 'Kamu sudah mendukung laporan ini'}, 409);
    }
    final l = _laporan.firstWhere((l) => l['id'] == int.parse(p[1]));
    return balas({...l, 'dukungan': (l['dukungan'] as int) + 1}, 201);
  }
  return balas({'detail': 'tidak ada'}, 404);
}

Future<void> _dukungDenganNim(WidgetTester tester, String nim) async {
  await tester.tap(find.text('LCD proyektor tidak bisa dimatikan'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Saya juga mengalami'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(EditableText).last, nim);
  await tester.tap(find.text('Lanjut'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    klien = MockClient(_server);
    nimSaya = null;
    didukungSaya.clear();
  });

  testWidgets('enam layar bisa dibuka', (tester) async {
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    expect(find.text('Laporan terbuka'), findsOneWidget);

    await tester.tap(find.text('Lapor baru'));
    await tester.pumpAndSettle();
    expect(find.text('Form Lapor'), findsOneWidget);
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Laporan'), findsOneWidget);
    // VL 4C: tidak ada di tab Ruang (aktif VL 4A), jadi finder tidak ganda.
    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Laporan'), findsOneWidget);
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sarpras'));
    await tester.pumpAndSettle();
    expect(find.text('Dasbor Sarpras'), findsOneWidget);

    await tester.tap(find.text('Publik'));
    await tester.pumpAndSettle();
    expect(find.text('Status Publik'), findsOneWidget);
  });

  testWidgets('Daftar-Detail berdampingan pada lebar >= 840', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Tombol power tidak merespons sejak kuliah pertama.'), findsOneWidget);

    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    expect(find.text('Dua lampu dekat papan tulis mati.'), findsOneWidget);
    expect(find.text('Detail Laporan'), findsNothing);
  });

  testWidgets('Daftar satu panel pada lebar < 600', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Laporan'), findsOneWidget);
    expect(find.text('Tombol power tidak merespons sejak kuliah pertama.'), findsNothing);
  });

  testWidgets('Ruang hanya menampilkan laporan yang belum Ditutup', (tester) async {
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    expect(find.text('LCD proyektor tidak bisa dimatikan'), findsOneWidget);
    expect(find.text('Stop kontak longgar'), findsNothing);
  });

  testWidgets('dukungan bertambah 1 lalu tombol jadi Sudah didukung', (tester) async {
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await _dukungDenganNim(tester, '249900001');
    expect(find.text('8'), findsOneWidget);
    expect(find.text('Sudah didukung'), findsOneWidget);
  });

  testWidgets('NIM yang sudah mendukung ditolak', (tester) async {
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await _dukungDenganNim(tester, '243401009');
    expect(find.text('Kamu sudah mendukung laporan ini'), findsOneWidget);
    expect(find.text('Sudah didukung'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
  });

  testWidgets('Form menolak judul kosong dan foto belum dipilih', (tester) async {
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lapor baru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Judul wajib diisi'), findsOneWidget);
    expect(find.text('Foto wajib dipilih'), findsOneWidget);
  });
}
