# Matriks Fitur x Platform LaporFas

Kartu: [#14](https://github.com/Rofidevv/pbp-proyek-raung/issues/14). Golongan setiap sel mengikuti bagian **Platform** di issue user story-nya. Platform yang tidak disebut di issue diisi **tidak ada** dan diberi fallback.

## Golongan

| Golongan | Arti |
| --- | --- |
| inti | Fitur hadir dengan perilaku yang sama. |
| disesuaikan | Fitur hadir, tetapi tampilan atau cara pakainya diubah untuk platform itu. |
| khusus platform | Fitur memakai kemampuan yang hanya ada atau hanya dibutuhkan di platform itu (kamera, layar lebar, printer, browser tanpa instalasi). |
| tidak ada | Fitur tidak dibuat di platform itu; kolom fallback menjelaskan jalan penggantinya. |

## Matriks

| Fitur | Android | Desktop | Web publik |
| --- | --- | --- | --- |
| [R-01](https://github.com/Rofidevv/pbp-proyek-raung/issues/1) Pindai QR ruang dan lihat laporan terbuka | khusus platform: kamera memindai QR pintu | tidak ada. Fallback: sarpras memilih ruang dari rekap per gedung (R-13) | disesuaikan: QR yang dibuka kamera bawaan HP menuju halaman `?ruang=<kode>` (R-12), baca-saja |
| [R-02](https://github.com/Rofidevv/pbp-proyek-raung/issues/2) Buat laporan baru dengan foto | khusus platform: foto diambil dengan kamera HP | tidak ada. Fallback: laporan dibuat mahasiswa di Android; desktop menerima dan menindaklanjuti | tidak ada. Fallback: halaman publik menampilkan teks "Lapor lewat aplikasi LaporFas di Android" |
| [R-03](https://github.com/Rofidevv/pbp-proyek-raung/issues/3) Dukungan "saya juga mengalami" sekali per NIM | inti | tidak ada. Fallback: sarpras melihat jumlah dukungan di antrean (R-10) | tidak ada. Fallback: jumlah dukungan ditampilkan sebagai angka saja |
| [R-04](https://github.com/Rofidevv/pbp-proyek-raung/issues/4) Ubah atau hapus laporan sendiri saat Menunggu | inti | tidak ada. Fallback: sarpras tidak mengubah isi laporan, cukup menetapkan urgensi final dan menulis tindak lanjut (R-10) | tidak ada. Fallback: web baca-saja; pelapor mengubah laporan di Android |
| [R-06](https://github.com/Rofidevv/pbp-proyek-raung/issues/6) Filter dan ruang aktif bertahan lintas layar | inti | inti | tidak ada. Fallback: ruang dipilih lewat parameter `?ruang=` di URL; yang tampil hanya laporan yang belum Ditutup |
| [R-07](https://github.com/Rofidevv/pbp-proyek-raung/issues/7) Daftar dan detail adaptif | disesuaikan: satu kolom dengan bottom navigation di bawah 600 px | disesuaikan: daftar dan detail berdampingan mulai 840 px | tidak ada. Fallback: halaman publik memakai satu daftar tanpa panel detail (R-12) |
| [R-08](https://github.com/Rofidevv/pbp-proyek-raung/issues/8) Daftar luring dan antrean laporan tertunda | inti | tidak ada. Fallback: saat luring tampil pesan gagal memuat dan tombol "Coba lagi" | tidak ada. Fallback: saat luring browser menampilkan pesan gagal memuat; muat ulang halaman setelah daring |
| [R-09](https://github.com/Rofidevv/pbp-proyek-raung/issues/9) Detail laporan: foto dan riwayat tindak lanjut | inti | inti | tidak ada. Fallback: daftar publik menampilkan judul, status, urgensi, dan jumlah dukungan; foto dan riwayat dilihat di aplikasi |
| [R-10](https://github.com/Rofidevv/pbp-proyek-raung/issues/10) Antrean prioritas sarpras dan tindak lanjut | tidak ada. Fallback: mahasiswa melihat status dan riwayat tindak lanjut di Detail Laporan (R-09) | khusus platform: tabel antrean di layar lebar | tidak ada. Fallback: status terbaru setiap laporan terlihat di halaman publik |
| [R-11](https://github.com/Rofidevv/pbp-proyek-raung/issues/11) Kabar status dan tutup laporan sendiri | inti | tidak ada. Fallback: sarpras melihat status Ditutup di antrean | tidak ada. Fallback: laporan yang sudah Ditutup hilang dari halaman publik |
| [R-12](https://github.com/Rofidevv/pbp-proyek-raung/issues/12) Web publik baca-saja status ruang | tidak ada. Fallback: mahasiswa memakai layar Pindai QR/Detail Ruang | tidak ada. Fallback: sarpras memakai rekap per gedung (R-13) | khusus platform: dibuka di browser tanpa instalasi dan tanpa login |
| [R-13](https://github.com/Rofidevv/pbp-proyek-raung/issues/13) Rekap per gedung dan cetak QR pintu | tidak ada. Fallback: mahasiswa memindai QR yang sudah tertempel di pintu | khusus platform: rekap di layar lebar dan cetak ke printer | tidak ada. Fallback: status per ruang terlihat lewat `?ruang=<kode>` |

R-05 (lima endpoint FastAPI) tidak masuk matriks karena berupa backend. Ketiga platform memakai API yang sama.
