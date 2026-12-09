import 'dart:io';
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
import 'package:raung/lokal.dart';
import 'package:raung/screens/detail_laporan_screen.dart';
import 'package:raung/screens/status_publik_screen.dart';
import 'package:raung/screens/pindai_qr_screen.dart';
import 'package:raung/screens/rekap_gedung_screen.dart';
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
      'diubah_pada': '2026-11-22T10:00:00',
    };

final _laporan = [
  {..._lap(12, 'VL 4A', 'LCD proyektor tidak bisa dimatikan', 'Tombol power tidak merespons sejak kuliah pertama.', 'Menunggu', 'Mendesak', 7), 'foto_url': '/laporan/12/foto'},
  _lap(15, 'VL 4C', 'Lampu depan mati', 'Dua lampu dekat papan tulis mati.', 'Menunggu', 'Mendesak', 5),
  _lap(11, 'VL 4A', 'Stop kontak longgar', 'Colokan di meja dosen mudah lepas.', 'Ditutup', 'Rendah', 2),
  _lap(14, 'VL 4C', 'Kursi patah 4 buah', 'Empat kursi barisan belakang patah kakinya.', 'Diproses', 'Rendah', 1),
  _lap(16, 'VL 4A', 'Kipas angin berisik', 'Kipas angin di tengah ruang berbunyi keras.', 'Selesai', 'Sedang', 2),
  {..._lap(17, 'VL 4C', 'Gorden sobek', 'Gorden jendela kedua sobek di bagian bawah.', 'Selesai', 'Rendah', 1), 'nim_pelapor': '249900004'},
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

// Lampu lebih lama dari LCD (sama-sama Mendesak, dukungan lebih sedikit); Kursi paling lama tetapi Rendah.
List<Map<String, dynamic>> _dataSarpras() => [
      for (final l in _laporan)
        {
          ...l,
          if (l['id'] == 15) 'dibuat_pada': '2026-11-18T08:00:00',
          if (l['id'] == 14) 'dibuat_pada': '2026-11-15T08:00:00',
        },
    ];

/// PATCH status dan POST tindak lanjut mengubah [data]; setiap permintaan selain GET dicatat ke [kiriman].
MockClient _klienSarpras(List<Map<String, dynamic>> data, List<String> kiriman) => MockClient((req) async {
      final p = req.url.pathSegments;
      if (req.method != 'GET') kiriman.add('${req.method} ${req.url.path} ${req.body}');
      if (req.method == 'GET' && req.url.path == '/laporan') return _balas(data);
      if (req.method == 'GET' && p.length == 2 && p[0] == 'laporan') {
        final l = data.firstWhere((l) => l['id'] == int.parse(p[1]));
        return _balas({...l, 'tindak_lanjut': _tindakLanjut[l['id']] ?? []});
      }
      if (req.method == 'PATCH' && p.length == 3 && p[2] == 'status') {
        final l = data.firstWhere((l) => l['id'] == int.parse(p[1]))..addAll(jsonDecode(req.body) as Map<String, dynamic>);
        return _balas({...l, 'tindak_lanjut': []});
      }
      if (req.method == 'POST' && p.length == 3 && p[2] == 'tindak-lanjut') {
        final catatan = (jsonDecode(req.body) as Map<String, dynamic>)['catatan_sarpras'];
        return _balas({
          'id': 50,
          'laporan_id': int.parse(p[1]),
          'catatan_sarpras': catatan,
          'ditutup_oleh_pelapor': false,
          'dibuat_pada': '2026-11-23T10:00:00',
        }, 201);
      }
      return _server(req);
    });

const _gedungK = {'kode': 'KL 2A', 'gedung': 'Gedung K', 'jadwal_pakai': 'Selasa 13.00-15.30', 'status_kelayakan': 'ada_laporan_terbuka'};

MockClient _klienRekap() => MockClient((req) async {
      final p = req.url.pathSegments;
      if (req.method == 'GET' && p.length == 1 && p[0] == 'ruang') return _balas([..._ruang, _gedungK]);
      if (req.method == 'GET' && p.length == 3 && p[1] == 'KL 2A') {
        return _balas([_lap(20, 'KL 2A', 'Gorden kelas sobek', 'Gorden jendela kiri sobek.', 'Diproses', 'Rendah', 1)]);
      }
      return _server(req);
    });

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
    ruangAktif.value = null;
    folderLokal = null;
    antrean.value = [];
  });

  testWidgets('Daftar luring menampilkan data terakhir berlabel Luring - data terakhir', (tester) async {
    final dir = Directory.systemTemp.createTempSync('laporfas_');
    addTearDown(() => dir.deleteSync(recursive: true));
    folderLokal = dir;
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();

    klien = MockClient((_) async => throw http.ClientException('luring'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Luring - data terakhir'), findsOneWidget);
    expect(find.text('Lampu depan mati'), findsOneWidget);
  });

  testWidgets('antrean Menunggu dikirim tampil di Daftar dengan pesan error', (tester) async {
    antrean.value = [
      Tertunda(
        id: 1,
        ruang: 'VL 4A',
        judul: 'Kran bocor',
        deskripsi: 'Kran wastafel menetes terus.',
        nim: '243401009',
        tipe: 'image/png',
        foto: Uint8List(0),
        galat: 'Tidak bisa menghubungi server. Periksa koneksi.',
      ),
    ];
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Menunggu dikirim'), findsOneWidget);
    expect(find.text('Kran bocor'), findsOneWidget);
    expect(find.text('Tidak bisa menghubungi server. Periksa koneksi.'), findsOneWidget);
  });

  testWidgets('web publik ?ruang= hanya menampilkan laporan terbuka ruang itu tanpa tombol', (tester) async {
    await tester.pumpWidget(const LaporFasApp(home: StatusPublikScreen(ruang: 'VL 4A')));
    await tester.pumpAndSettle();
    expect(find.text('LCD proyektor tidak bisa dimatikan'), findsOneWidget);
    expect(find.text('Kipas angin berisik'), findsOneWidget);
    expect(find.text('Menunggu · 7 mengalami'), findsOneWidget);
    expect(find.text('Stop kontak longgar'), findsNothing);
    expect(find.text('Lampu depan mati'), findsNothing);
    expect(find.text('VL 4C'), findsNothing);
    expect(find.byType(FButton), findsNothing);
  });

  testWidgets('web publik kode ruang tak dikenal menampilkan Ruang tidak ditemukan', (tester) async {
    await tester.pumpWidget(const LaporFasApp(home: StatusPublikScreen(ruang: 'VL 5J')));
    await tester.pumpAndSettle();
    expect(find.text('Ruang tidak ditemukan'), findsOneWidget);
    expect(find.text('VL 4A'), findsNothing);
    expect(find.text('LCD proyektor tidak bisa dimatikan'), findsNothing);
  });

  test('QR pintu berisi URL web publik ruang dan pemindai membaca kodenya', () {
    expect(urlRuang('VL 4A'), 'https://rofidevv.github.io/pbp-proyek-raung/?ruang=VL+4A');
    expect(kodeDariQr(urlRuang('VL 4A')), 'VL 4A');
    expect(kodeDariQr(' VL 4A\n'), 'VL 4A'); // QR lama berisi kode polos
  });

  testWidgets('Rekap menghitung laporan terbuka per gedung dan bisa disaring per status', (tester) async {
    tester.view.physicalSize = const Size(1240, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    klien = _klienRekap();
    await tester.pumpWidget(const LaporFasApp(home: RekapGedungScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Gedung V · 5 laporan'), findsOneWidget); // #11 Ditutup tidak dihitung
    expect(find.text('Gedung K · 1 laporan'), findsOneWidget);

    await tester.tap(find.text('Menunggu'));
    await tester.pumpAndSettle();
    expect(find.text('Gedung V · 2 laporan'), findsOneWidget);
    expect(find.text('Gedung K · 0 laporan'), findsOneWidget);

    await tester.tap(find.text('Diproses'));
    await tester.pumpAndSettle();
    expect(find.text('Gedung V · 1 laporan'), findsOneWidget);
    expect(find.text('Gedung K · 1 laporan'), findsOneWidget);
  });

  testWidgets('Cetak QR satu halaman per ruang terpilih; tanpa pilihan menampilkan pesan', (tester) async {
    tester.view.physicalSize = const Size(1240, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    klien = _klienRekap();
    final halaman = <int>[];
    final asli = cetakPdf;
    addTearDown(() => cetakPdf = asli);
    cetakPdf = (doc) async {
      await doc.save(); // memastikan QR benar-benar dirender
      halaman.add(doc.document.pdfPageList.pages.length);
    };
    await tester.pumpWidget(const LaporFasApp(home: RekapGedungScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cetak QR'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih ruang atau gedung terlebih dahulu'), findsOneWidget);
    expect(halaman, isEmpty);
    await tester.tap(find.text('Gedung V · 5 laporan'));
    await tester.tap(find.text('KL 2A'));
    await tester.pump();
    await tester.tap(find.text('Cetak QR'));
    await tester.pumpAndSettle();
    expect(halaman, [3]); // VL 4A + VL 4C dari gedung, KL 2A dari ruang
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

    await tester.ensureVisible(find.text('Kursi patah 4 buah'));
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

  testWidgets('Kabar menampilkan laporan Selesai milik NIM sendiri dengan tanggal perubahan', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var lap15 = Map<String, dynamic>.of(_laporan.firstWhere((l) => l['id'] == 15));
    klien = MockClient((req) async => req.method == 'GET' && req.url.path == '/laporan'
        ? _balas([for (final l in _laporan) l['id'] == 15 ? lap15 : l])
        : _server(req));
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Isi NIM'), findsOneWidget);
    expect(find.text('Kipas angin berisik'), findsOneWidget);

    await tester.tap(find.text('Isi NIM'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).last, '243401009');
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Kipas angin berisik'), findsNWidgets(2));
    expect(find.text('Diperbarui 22/11/2026'), findsOneWidget);
    expect(find.text('Gorden sobek'), findsOneWidget);
    expect(find.text('Lampu depan mati'), findsOneWidget);

    lap15 = {...lap15, 'status': 'Selesai', 'diubah_pada': '2026-11-25T08:00:00'};
    await tester.tap(find.byIcon(FLucideIcons.refreshCw));
    await tester.pumpAndSettle();
    expect(find.text('Lampu depan mati'), findsNWidgets(2));
    expect(find.text('Diperbarui 25/11/2026'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Lampu depan mati').first).dy < tester.getTopLeft(find.text('Kipas angin berisik').first).dy,
      isTrue,
    );
  });

  testWidgets('Tutup laporan hanya untuk laporan Selesai milik NIM sendiri', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    nimSaya = '243401009';
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gorden sobek'));
    await tester.pumpAndSettle();
    expect(find.text('Tutup laporan'), findsNothing);
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kursi patah 4 buah'));
    await tester.pumpAndSettle();
    expect(find.text('Tutup laporan'), findsNothing);
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kipas angin berisik').first);
    await tester.pumpAndSettle();
    expect(find.text('Tutup laporan'), findsOneWidget);
    expect(tester.widget<FButton>(find.ancestor(of: find.text('Tutup laporan'), matching: find.byType(FButton))).onPress, isNotNull);
  });

  testWidgets('Tutup meminta konfirmasi, lalu laporan hilang dari Kabar dan Ruang', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    nimSaya = '243401009';
    final data = [for (final l in _laporan) Map<String, dynamic>.of(l)];
    final kipas = data.firstWhere((l) => l['id'] == 16);
    const ditutup = {
      'id': 9,
      'laporan_id': 16,
      'catatan_sarpras': 'Ditutup oleh pelapor sesudah memeriksa hasil perbaikan',
      'ditutup_oleh_pelapor': true,
      'dibuat_pada': '2026-11-23T09:00:00',
    };
    String? nimTutup;
    klien = MockClient((req) async {
      final p = req.url.pathSegments;
      if (req.method == 'POST' && req.url.path == '/laporan/16/tutup') {
        nimTutup = jsonDecode(req.body)['nim'];
        kipas['status'] = 'Ditutup';
        return _balas({...kipas, 'tindak_lanjut': [ditutup]});
      }
      if (req.method == 'GET' && req.url.path == '/laporan/16') {
        return _balas({...kipas, 'tindak_lanjut': kipas['status'] == 'Ditutup' ? [ditutup] : []});
      }
      if (req.method == 'GET' && req.url.path == '/laporan') return _balas(data);
      if (req.method == 'GET' && p.length == 3 && p[0] == 'ruang' && p[2] == 'laporan') {
        return _balas([for (final l in data) if (l['ruang'] == p[1]) l]);
      }
      return _server(req);
    });
    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    expect(find.text('Kipas angin berisik'), findsOneWidget);

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kipas angin berisik').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tutup laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Tutup laporan ini?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Tutup laporan ini?'), findsNothing);
    expect(nimTutup, isNull);

    await tester.tap(find.text('Tutup laporan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(nimTutup, '243401009');
    expect(find.text('Sudah ditutup'), findsOneWidget);
    expect(tester.widget<FButton>(find.ancestor(of: find.text('Sudah ditutup'), matching: find.byType(FButton))).onPress, isNull);
    expect(find.text('Laporan ditutup.'), findsOneWidget);
    expect(find.text('Ditutup oleh pelapor sesudah memeriksa hasil perbaikan'), findsOneWidget);

    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    expect(find.text('Kipas angin berisik'), findsOneWidget);
    expect(find.text('Belum ada laporanmu yang selesai diperbaiki.'), findsOneWidget);

    await tester.tap(find.text('Ruang'));
    await tester.pumpAndSettle();
    expect(find.text('Kipas angin berisik'), findsNothing);
    expect(find.text('LCD proyektor tidak bisa dimatikan'), findsOneWidget);
  });

  testWidgets('Filter Menunggu di Daftar bertahan setelah Detail dibuka lalu ditutup', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final menunggu = find.widgetWithText(FButton, 'Menunggu');
    bool terpilih(Finder f) => tester.widget<FButton>(f).variant == FButtonVariant.primary;

    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(menunggu);
    await tester.pumpAndSettle();
    expect(find.text('Kipas angin berisik'), findsNothing);
    expect(find.text('Kursi patah 4 buah'), findsNothing);
    expect(find.text('Lampu depan mati'), findsOneWidget);

    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Laporan'), findsOneWidget);
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();

    expect(terpilih(menunggu), isTrue);
    expect(find.text('Kipas angin berisik'), findsNothing);
    expect(find.text('Lampu depan mati'), findsOneWidget);
  });

  testWidgets('Ruang aktif sama di Daftar dan Ruang sampai Semua ruang ditekan', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vl4c = find.widgetWithText(FButton, 'VL 4C');

    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(vl4c);
    await tester.pumpAndSettle();
    expect(find.text('Lampu depan mati'), findsOneWidget);

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(tester.widget<FButton>(vl4c).variant, FButtonVariant.primary);
    expect(find.text('LCD proyektor tidak bisa dimatikan'), findsNothing);
    expect(find.text('Lampu depan mati'), findsOneWidget);

    await tester.tap(find.text('Lampu depan mati'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(FLucideIcons.arrowLeft));
    await tester.pumpAndSettle();
    expect(find.text('LCD proyektor tidak bisa dimatikan'), findsNothing);

    await tester.tap(find.text('Ruang'));
    await tester.pumpAndSettle();
    expect(find.text('Lampu depan mati'), findsOneWidget);
    expect(find.text('LCD proyektor tidak bisa dimatikan'), findsNothing);

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FButton, 'Semua ruang'));
    await tester.pumpAndSettle();
    expect(find.text('LCD proyektor tidak bisa dimatikan'), findsOneWidget);
    expect(vl4c, findsNothing);
  });

  testWidgets('Filter tanpa hasil menampilkan Tidak ada laporan untuk filter ini', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LaporFasApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FButton, 'Ditutup'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FButton, 'Mendesak'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada laporan untuk filter ini'), findsOneWidget);
    expect(find.byType(DetailLaporan), findsNothing);
  });

  group('Dasbor Sarpras desktop', () {
    Future<void> bukaSarpras(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1240, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const LaporFasApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sarpras'));
      await tester.pumpAndSettle();
    }

    final tabel = find.byType(DataTable);
    final panel = find.byType(DetailLaporan);
    Finder dalamTabel(String teks) => find.descendant(of: tabel, matching: find.text(teks));
    Finder dalamPanel(Finder f) => find.descendant(of: panel, matching: f);
    final desktopSaja = TargetPlatformVariant.only(TargetPlatform.windows);

    testWidgets('Antrean sarpras urut urgensi lalu yang paling lama menunggu, panel di kanan', (tester) async {
      klien = _klienSarpras(_dataSarpras(), []);
      await bukaSarpras(tester);
      double y(String judul) => tester.getTopLeft(dalamTabel(judul)).dy;

      expect(y('Lampu depan mati'), lessThan(y('LCD proyektor tidak bisa dimatikan')));
      expect(y('LCD proyektor tidak bisa dimatikan'), lessThan(y('Kursi patah 4 buah')));
      expect(dalamTabel('Kipas angin berisik'), findsNothing);
      expect(dalamTabel('Stop kontak longgar'), findsNothing);
      expect(tester.getRect(dalamTabel('Status')).right, lessThanOrEqualTo(tester.getRect(panel).left));
      expect(find.text('Catatan tindak lanjut'), findsOneWidget);
    }, variant: desktopSaja);

    testWidgets('Ubah urgensi final langsung memindahkan laporan di antrean', (tester) async {
      final kiriman = <String>[];
      klien = _klienSarpras(_dataSarpras(), kiriman);
      await bukaSarpras(tester);
      double y(String judul) => tester.getTopLeft(dalamTabel(judul)).dy;

      await tester.tap(dalamTabel('Kursi patah 4 buah'));
      await tester.pumpAndSettle();
      await tester.tap(dalamPanel(find.widgetWithText(FButton, 'Mendesak')));
      await tester.pumpAndSettle();

      expect(kiriman, ['PATCH /laporan/14/status {"status":"Diproses","urgensi":"Mendesak"}']);
      expect(y('Kursi patah 4 buah'), lessThan(y('Lampu depan mati')));
      expect(dalamPanel(find.text('Kursi patah 4 buah')), findsOneWidget);
      expect(find.text('Urgensi final diubah menjadi Mendesak.'), findsOneWidget);
    }, variant: desktopSaja);

    testWidgets('Tindak lanjut kosong ditolak, catatan terisi tersimpan', (tester) async {
      final kiriman = <String>[];
      klien = _klienSarpras(_dataSarpras(), kiriman);
      await bukaSarpras(tester);

      await tester.tap(find.text('Simpan catatan'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan tindak lanjut wajib diisi'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), '   ');
      await tester.tap(find.text('Simpan catatan'));
      await tester.pumpAndSettle();
      expect(find.text('Catatan tindak lanjut wajib diisi'), findsOneWidget);
      expect(kiriman, isEmpty);

      await tester.enterText(find.byType(EditableText), 'Teknisi mengganti dua lampu.');
      await tester.tap(find.text('Simpan catatan'));
      await tester.pumpAndSettle();
      expect(kiriman, ['POST /laporan/15/tindak-lanjut {"catatan_sarpras":"Teknisi mengganti dua lampu."}']);
      expect(find.text('Teknisi mengganti dua lampu.'), findsOneWidget);
      expect(find.text('Belum ada tindak lanjut'), findsNothing);
      expect(find.text('Tindak lanjut tersimpan.'), findsOneWidget);
    }, variant: desktopSaja);

    testWidgets('Tandai Selesai meminta konfirmasi lalu laporan keluar dari antrean', (tester) async {
      final kiriman = <String>[];
      klien = _klienSarpras(_dataSarpras(), kiriman);
      await bukaSarpras(tester);

      await tester.tap(dalamTabel('LCD proyektor tidak bisa dimatikan'));
      await tester.pumpAndSettle();
      // _JejakStatus juga memuat teks "Selesai", jadi cari tombolnya.
      final selesai = dalamPanel(find.widgetWithText(FButton, 'Selesai'));
      await tester.tap(selesai);
      await tester.pumpAndSettle();
      expect(find.text('Tandai selesai?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(kiriman, isEmpty);

      await tester.tap(selesai);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(FDialog), matching: find.text('Selesai')));
      await tester.pumpAndSettle();

      expect(kiriman, ['PATCH /laporan/12/status {"status":"Selesai","urgensi":"Mendesak"}']);
      expect(dalamTabel('LCD proyektor tidak bisa dimatikan'), findsNothing);
      expect(find.text('Status diubah menjadi Selesai.'), findsOneWidget);
    }, variant: desktopSaja);
  });
}
