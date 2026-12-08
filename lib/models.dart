enum StatusLaporan {
  menunggu('Menunggu'),
  diproses('Diproses'),
  selesai('Selesai'),
  ditutup('Ditutup');

  const StatusLaporan(this.label);
  final String label;
}

// Urutan dari rendah ke mendesak; index dipakai untuk mengurutkan antrean sarpras.
enum Urgensi {
  rendah('Rendah'),
  sedang('Sedang'),
  mendesak('Mendesak');

  const Urgensi(this.label);
  final String label;
}

// Urutan dari layak ke tidak layak; index dipakai LabelTingkat.
enum KelayakanRuang {
  layak('layak', 'Layak'),
  adaLaporanTerbuka('ada_laporan_terbuka', 'Ada laporan terbuka'),
  tidakLayak('tidak_layak', 'Tidak layak');

  const KelayakanRuang(this.kode, this.label);
  final String kode;
  final String label;
}

class Ruang {
  const Ruang({
    required this.kode,
    required this.gedung,
    required this.jadwalPakai,
    required this.statusKelayakan,
  });

  factory Ruang.fromJson(Map<String, dynamic> j) => Ruang(
        kode: j['kode'],
        gedung: j['gedung'],
        jadwalPakai: j['jadwal_pakai'],
        statusKelayakan: KelayakanRuang.values.firstWhere((k) => k.kode == j['status_kelayakan']),
      );

  final String kode;
  final String gedung;
  final String jadwalPakai;
  final KelayakanRuang statusKelayakan;
}

class Laporan {
  const Laporan({
    required this.id,
    required this.ruang,
    required this.judul,
    required this.deskripsi,
    this.fotoUrl,
    required this.status,
    required this.urgensi,
    required this.nimPelapor,
    required this.dukungan,
    required this.dibuatPada,
    required this.diubahPada,
  });

  factory Laporan.fromJson(Map<String, dynamic> j) => Laporan(
        id: j['id'],
        ruang: j['ruang'],
        judul: j['judul'],
        deskripsi: j['deskripsi'],
        fotoUrl: j['foto_url'],
        status: StatusLaporan.values.firstWhere((s) => s.label == j['status']),
        urgensi: Urgensi.values.firstWhere((u) => u.label == j['urgensi']),
        nimPelapor: j['nim_pelapor'],
        dukungan: j['dukungan'],
        dibuatPada: DateTime.parse(j['dibuat_pada']),
        diubahPada: DateTime.parse(j['diubah_pada']),
      );

  final int id;
  final String ruang; // kode Ruang
  final String judul;
  final String deskripsi;
  final String? fotoUrl;
  final StatusLaporan status;
  final Urgensi urgensi;
  final String nimPelapor;
  final int dukungan;
  final DateTime dibuatPada;
  final DateTime diubahPada;
}

class TindakLanjut {
  const TindakLanjut({required this.catatanSarpras, required this.ditutupOlehPelapor, required this.dibuatPada});

  factory TindakLanjut.fromJson(Map<String, dynamic> j) => TindakLanjut(
        catatanSarpras: j['catatan_sarpras'],
        ditutupOlehPelapor: j['ditutup_oleh_pelapor'],
        dibuatPada: DateTime.parse(j['dibuat_pada']),
      );

  final String catatanSarpras;
  final bool ditutupOlehPelapor;
  final DateTime dibuatPada;
}
