import 'dart:convert';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';
import 'package:http/testing.dart';

import 'package:raung/api.dart';
import 'package:raung/main.dart';
import 'package:raung/screens/daftar_laporan_screen.dart';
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
  {..._lap(12, 'VL 4A', 'LCD proyektor tidak bisa dimatikan', 'Tombol power tidak merespons sejak kuliah pertama.', 'Menunggu', 'Mendesak', 7), 'foto_url': '/laporan/12/foto'},
  _lap(15, 'VL 4C', 'Lampu depan mati', 'Dua lampu dekat papan tulis mati.', 'Menunggu', 'Mendesak', 5),
  _lap(11, 'VL 4A', 'Stop kontak longgar', 'Colokan di meja dosen mudah lepas.', 'Ditutup', 'Rendah', 2),
  _lap(14, 'VL 4C', 'Kursi patah 4 buah', 'Empat kursi barisan belakang patah kakinya.', 'Diproses', 'Rendah', 1),
];

final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=');

// Urutan seperti server: terbaru dulu.
const _tindakLanjut = {
  12: [
    {'id': 2, 'laporan_id': 12, 'catatan_sarpras': 'Remote proyektor cadangan sudah diantar.', 'ditutup_oleh_pelapor': false, 'dibuat_pada': '2026-11-22T10:00:00'},
    {'id': 1, 'laporan_id': 12, 'catatan_sarpras': 'Teknisi memeriksa tombol power.', 'ditutup_oleh_pelapor': false, 'dibuat_pada': '2026-11-21T08:30:00'},
  ],
};

http.Response _balas(Object isi, [int kode = 200]) =>
    http.Response(jsonEncode(isi), kode, headers: {'content-type': 'application/json; charset=utf-8'});

Future<http.Response> _server(http.Request req) async {
  final p = req.url.pathSegments;
  if (req.method == 'GET' && p.length == 1 && p[0] == 'ruang') return _balas(_ruang);
  if (req.method == 'GET' && p.length == 1 && p[0] == 'laporan') return _balas(_laporan);
  if (req.method == 'GET' && p.length == 3 && p[0] == 'ruang' && p[2] == 'laporan') {
    return _balas([for (final l in _laporan) if (l['ruang'] == p[1]) l]);
  }
  if (req.method == 'GET' && p.length == 2 && p[0] == 'laporan') {
    final id = int.parse(p[1]);
    for (final l in _laporan) {
      if (l['id'] == id) return _balas({...l, 'tindak_lanjut': _tindakLanjut[id] ?? []});
    }
  }
  if (req.method == 'GET' && p.length == 3 && p[0] == 'laporan' && p[2] == 'foto') {
    return http.Response.bytes(_png, 200, headers: {'content-type': 'image/png'});
  }
  if (req.method == 'POST' && p.length == 3 && p[0] == 'laporan' && p[2] == 'dukungan') {
    if (jsonDecode(req.body)['nim'] == '243401009') {
      return _balas({'detail': 'Kamu sudah mendukung laporan ini'}, 409);
    }
    final l = _laporan.firstWhere((l) => l['id'] == int.parse(p[1]));
    return _balas({...l, 'dukungan': (l['dukungan'] as int) + 1}, 201);
  }
  return _balas({'detail': 'tidak ada'}, 404);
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

  testWidgets('Detail menampilkan riwayat tindak lanjut atau Belum ada tindak lanjut', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Teknisi memeriksa tombol power.'), findsOneWidget);
    expect(find.text('Remote proyektor cadangan sudah diantar.'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada tindak lanjut'), findsOneWidget);
    expect(find.text('Laporan ini tidak punya foto.'), findsOneWidget);
  });

  testWidgets('Foto dibuka penuh, Escape menutup, kembali ke posisi daftar semula', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantik = tester.ensureSemantics();

    final banyak = [
      for (var i = 1; i <= 20; i++)
        {
          ..._lap(100 + i, 'VL 4A', 'Laporan uji $i', 'Deskripsi uji $i.', 'Menunggu', 'Sedang', 1),
          'foto_url': '/laporan/${100 + i}/foto',
        },
    ];
    klien = MockClient((req) async => req.method == 'GET' && req.url.path == '/laporan' ? _balas(banyak) : _server(req));

    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    final gulir = find.descendant(of: find.byType(DaftarLaporanScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Laporan uji 15'), 200, scrollable: gulir);
    await tester.pumpAndSettle();
    final sebelum = tester.state<ScrollableState>(gulir).position.pixels;
    expect(sebelum, greaterThan(0));

    await tester.tap(find.text('Laporan uji 15'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Buka foto penuh'));
    await tester.pumpAndSettle();
    expect(find.text('Foto Laporan'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Detail Laporan'), findsOneWidget);
    expect(find.text('Foto Laporan'), findsNothing);

    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    expect(tester.state<ScrollableState>(gulir).position.pixels, sebelum);
    semantik.dispose();
  });

  testWidgets('Ubah dan Hapus hanya untuk laporan Menunggu milik NIM sendiri', (tester) async {
    nimSaya = '243401009';
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kursi patah 4 buah'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();

    nimSaya = '249900001';
    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah'), findsNothing);
  });

  testWidgets('Ubah mengirim judul baru dan mempertahankan ruang serta urgensi', (tester) async {
    nimSaya = '243401009';
    Map<String, dynamic>? terkirim;
    var lap15 = Map<String, dynamic>.of(_laporan.firstWhere((l) => l['id'] == 15));
    klien = MockClient((req) async {
      if (req.url.path == '/laporan/15' && req.method == 'PUT') {
        terkirim = jsonDecode(req.body);
        lap15 = {...lap15, ...terkirim!};
      }
      if (req.url.path == '/laporan/15') return _balas({...lap15, 'tindak_lanjut': []});
      if (req.method == 'GET' && req.url.path == '/laporan') {
        return _balas([for (final l in _laporan) l['id'] == 15 ? lap15 : l]);
      }
      return _server(req);
    });
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Laporan'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).first, 'Lampu depan mati dua');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(terkirim, {
      'ruang': 'VL 4C',
      'judul': 'Lampu depan mati dua',
      'deskripsi': 'Dua lampu dekat papan tulis mati.',
      'urgensi': 'Mendesak',
    });
    expect(find.text('Detail Laporan'), findsOneWidget);
    expect(find.text('Lampu depan mati dua'), findsOneWidget);
    expect(find.text('Perubahan tersimpan.'), findsOneWidget);
  });

  testWidgets('Hapus meminta konfirmasi lalu laporan hilang dari daftar', (tester) async {
    nimSaya = '243401009';
    final sisa = [..._laporan];
    var dihapus = 0;
    klien = MockClient((req) async {
      final p = req.url.pathSegments;
      if (req.method == 'DELETE' && p.length == 2 && p[0] == 'laporan') {
        dihapus++;
        final l = sisa.firstWhere((l) => l['id'] == int.parse(p[1]));
        sisa.remove(l);
        return _balas(l);
      }
      if (req.method == 'GET' && req.url.path == '/laporan') return _balas(sisa);
      return _server(req);
    });
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus laporan ini?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus laporan ini?'), findsNothing);
    expect(find.text('Detail Laporan'), findsOneWidget);
    expect(dihapus, 0);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();

    expect(dihapus, 1);
    expect(find.text('Daftar Laporan'), findsOneWidget);
    expect(find.text('Detail Laporan'), findsNothing);
    expect(find.text('Lampu depan mati'), findsNothing);
    expect(find.text('Laporan dihapus.'), findsOneWidget);
  });
}
