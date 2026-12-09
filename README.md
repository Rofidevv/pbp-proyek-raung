# LaporFas - Repository Proyek Kelompok raung
## 1. Nama dan Anggota

- **Nama kelompok:** raung
- **Nama aplikasi:** LaporFas
- **Mode pengerjaan:** individu (solo)
- **Repository:** <https://github.com/Rofidevv/pbp-proyek-raung>

| Nama | NIM | Akun GitHub |
| --- | --- | --- |
| ROFI'UL KHAQIM | 243401009 | [Rofidevv](https://github.com/Rofidevv) |

## 2. Ringkasan Usulan Proyek v2

Kerusakan fasilitas ruang kelas tidak punya jalur pelaporan yang jelas. Laporan disampaikan lisan atau lewat chat informal yang tidak tercatat, sehingga mudah hilang, tidak terlacak, dan tidak ada kepastian ditindaklanjuti. Contoh yang saya alami: AC ruang kelas tidak bisa swing dan LCD proyektor tidak bisa dimatikan, tetapi tidak ada jalur lapor yang jelas.

LaporFas menggabungkan banyak keluhan atas kerusakan yang sama menjadi satu laporan:
- mahasiswa memindai QR di pintu ruang untuk melihat laporan yang sudah ada, lalu menekan **"saya juga mengalami"** atau membuat laporan baru dengan foto;
- satu NIM hanya boleh memberi satu dukungan per laporan, sehingga tidak ada laporan ganda;
- petugas sarana (sarpras) menetapkan urgensi final, menindaklanjuti secara tercatat, dan bekerja dari antrean terurut prioritas;
- pelapor menerima kabar status, memverifikasi hasil perbaikan, lalu menutup laporannya sendiri.

Alur: pindai QR -> daftar laporan ruang -> ikut melapor atau lapor baru + foto -> urgensi awal otomatis dan urgensi final sarpras -> tindak lanjut -> kabar status -> pelapor verifikasi dan menutup.

Platform: **Android** untuk mahasiswa di depan ruang (QR, kamera, kabar status); **desktop** untuk sarpras (antrean prioritas, rekap per gedung, cetak QR); **web publik baca-saja** untuk status ruang dan daftar laporan tanpa instalasi.

## 3. Kontrak Lima Unsur

1. **CRUD daftar-detail-form** - mahasiswa menambah, melihat daftar dan detail, mengubah, dan menghapus laporan kerusakannya sendiri pada data Laporan.
2. **API backend (FastAPI)** - `GET /laporan`, `POST /laporan`, `GET /laporan/{id}`, `PUT /laporan/{id}`, `PATCH /laporan/{id}/status`, `DELETE /laporan/{id}`; endpoint pendukung: `GET /ruang/{kode}/laporan`, `POST /laporan/{id}/dukungan`, `POST /laporan/{id}/tindak-lanjut`, `POST /laporan/{id}/tutup`.
   Kode, cara menjalankan, dan tabel endpoint lengkap ada di [`backend/README.md`](backend/README.md).
3. **Layout adaptif** - di HP daftar satu kolom dengan bottom navigation; di layar lebar dua kolom daftar-detail berdampingan; desktop sarpras berupa tabel antrean.
4. **State lintas layar** - filter status (Menunggu/Diproses/Selesai/Ditutup), filter urgensi, dan ruang aktif hasil pindai QR dipakai bersama di layar Daftar, Detail Ruang, dan Status.
5. **Penyimpanan lokal** - cache daftar terakhir, pilihan filter, dan antrean lapor luring yang dikirim ulang saat daring.

## 4. Batasan dan Backlog Awal

**Batasan (pagu):** 3 entitas dan 6 layar.

- Entitas: **Laporan** (judul, deskripsi, ruang, foto, status, urgensi, nimPelapor, pendukung), **Ruang** (kode, gedung, jadwalPakai, statusKelayakan), **TindakLanjut** (idLaporan, catatanSarpras, tanggal, ditutupOlehPelapor).
- `pendukung` adalah daftar NIM yang menekan "saya juga mengalami". Daftar ini disimpan di server untuk menolak dukungan ganda, jadi tidak perlu entitas keempat. Respons API hanya memuat jumlahnya (`dukungan`) supaya NIM pendukung tidak terbuka di web publik. `kode` ruang adalah isi QR di pintu.
- Layar: (1) Pindai QR/Detail Ruang, (2) Daftar Laporan, (3) Detail Laporan, (4) Form Lapor, (5) Dasbor Sarpras, (6) Status Publik Web.
- Backend FastAPI. Frontend Flutter. Tidak ada autentikasi penuh, notifikasi push, atau fitur di luar enam layar.

**Backlog awal**.

| No | Butir backlog | Unsur kontrak |
| --- | --- | --- |
| R-01 | Sebagai mahasiswa, saya ingin memindai QR ruang dan melihat laporan yang sudah ada di ruang itu, supaya saya tidak membuat laporan ganda. | State lintas layar; layout adaptif |
| R-02 | Sebagai mahasiswa, saya ingin membuat laporan baru dengan foto dan deskripsi, supaya kerusakan tercatat lengkap. | CRUD (create) |
| R-03 | Sebagai mahasiswa, saya ingin menekan "saya juga mengalami" sekali per laporan, supaya dukungan terhitung tanpa laporan ganda. | API (POST dukungan, unik per NIM) |
| R-04 | Sebagai mahasiswa, saya ingin mengubah atau menghapus laporan saya selama statusnya Menunggu, supaya saya bisa memperbaiki kesalahan. | CRUD (update, delete) |
| R-05 | Sebagai pengembang, saya ingin lima endpoint inti FastAPI berjalan, supaya aplikasi Flutter punya sumber data nyata. | API backend sendiri |
| R-06 | Sebagai pengguna, saya ingin filter status, urgensi, dan ruang aktif bertahan saat berpindah layar, supaya konteks tidak hilang. | State lintas layar |
| R-07 | Sebagai sarpras, saya ingin daftar dan detail tampil berdampingan di layar lebar dan satu kolom di HP, supaya pekerjaan cepat di desktop dan tetap nyaman di HP. | Layout adaptif |
| R-08 | Sebagai mahasiswa, saya ingin daftar terakhir tetap terbuka saat luring dan laporan tertunda terkirim saat daring, supaya laporan tidak hilang. | Penyimpanan lokal |

## 5. Product Goal

Mahasiswa pengguna ruang kelas dan petugas sarana punya satu jalur laporan kerusakan yang tercatat dan terlacak statusnya, tanpa laporan lisan atau chat informal yang mudah hilang.

## 6. Peran

| Peran | Dipegang oleh | Tanggung jawab |
| --- | --- | --- |
| Product Owner | ROFI'UL KHAQIM | Menjaga urutan product backlog dan berbicara dengan narasumber |
| Scrum Master | ROFI'UL KHAQIM | Menjaga ritme sprint, menulis standup, mengangkat hambatan ke dosen |
| Developer | ROFI'UL KHAQIM | Mengerjakan kartu sampai memenuhi definition of done |

Mode pengerjaan individu: ketiga peran dipegang orang yang sama.

## 7. Papan Tugas

Papan Scrum: <https://github.com/users/Rofidevv/projects/2>

Lima kolom: Product backlog, Sprint ini, Sedang dikerjakan, Dicek, Selesai. 

Product backlog berisi 13 user story (R-01 sampai R-13), kartu Sprint 1 (S1-01 sampai S1-06), dan kartu teknis Sprint 3 (S3-01) dan Sprint 4 (S4-01). Field **Sprint** di papan (Sprint 1 sampai Sprint 4) mencatat sprint tempat kartu dikerjakan; kolom Sprint ini dipakai ulang setiap sprint.

## 8. Sprint

### Sprint 1

**Sprint goal:** Matriks fitur x platform, wireframe adaptif, dan app skeleton LaporFas yang berjalan di Android dan Chrome, sehingga sprint 2 bisa langsung mengisi fitur.

**Sprint backlog** (kartu rancangan):

| Kartu | Pekerjaan | Selesai bila |
| --- | --- | --- |
| #14 | Matriks Fitur x Platform, 6 fitur atau lebih | Matriks 3 platform x 6 fitur tersimpan di `docs/matriks-fitur-platform.md`; setiap sel "tidak ada" punya fallback; sudah dibaca satu orang lain. |
| #15 | Wireframe Pindai QR/Detail Ruang, compact dan lebar | Dua wireframe (lebar < 600 dan >= 840) tersimpan di `docs/wireframe/`; sudah dibaca satu orang lain. |
| #16 | Wireframe Dasbor Sarpras, compact dan lebar | Dua wireframe tersimpan di `docs/wireframe/`; sudah dibaca satu orang lain. |
| #17 | App skeleton: enam layar dengan judul dan navigasi | `flutter run -d chrome` dan `flutter run -d <android>` membuka 6 layar; isi masih data contoh. |
| #18 | Satu layar adaptif Daftar-Detail dengan data contoh | Pada lebar >= 840 daftar dan detail berdampingan; pada lebar < 600 hanya satu panel; memakai `LayoutBuilder`, tanpa cabang `Platform.isAndroid`. |
| #19 | Draf bentuk API: 3 endpoint dan contoh JSON | README memuat dua entitas berelasi, tiga endpoint, dan contoh JSON; sudah dibaca satu orang lain. |

### Sprint 2

**Tanggal:** 27 November 2026 (satu hari).

**Sprint goal:** Mahasiswa bisa memindai QR ruang, melihat laporan terbuka, membuat laporan dengan foto, dan mendukung laporan dari Android memakai data backend, dengan daftar dan detail yang tampil adaptif di HP dan desktop.

**Sprint backlog** (kartu fitur):

| Kartu | Pekerjaan | Selesai bila |
| --- | --- | --- |
| #1 | R-01 Pindai QR ruang dan lihat laporan terbuka | QR ruang menampilkan hanya laporan ruang itu yang belum Ditutup, paling lambat 3 detik; QR tidak dikenali menampilkan "Ruang tidak dikenali" dan tombol "Coba lagi". |
| #2 | R-02 Buat laporan baru dengan foto | Form menolak judul kosong atau foto belum dipilih; laporan muncul di daftar ruang paling lambat 5 detik setelah "Simpan"; foto lebih dari 5 MB ditolak dengan "Ukuran foto maksimal 5 MB" tanpa menghapus isi form. |
| #3 | R-03 Dukungan "saya juga mengalami" sekali per NIM | Dukungan bertambah tepat 1 dan tombol menjadi "Sudah didukung"; NIM yang sama ditolak 409 dengan pesan "Kamu sudah mendukung laporan ini"; angka di Android dan web publik sama paling lambat 10 detik. |
| #7 | R-07 Daftar dan detail adaptif di HP dan desktop | Pada lebar >= 840 px daftar dan detail berdampingan tanpa scroll horizontal; pada lebar < 600 px hanya satu panel dan detail terbuka sebagai halaman penuh dengan tombol kembali; breakpoint memakai `LayoutBuilder`, tanpa `Platform.isAndroid`/`Platform.isIOS`. |

Setiap kartu mengikuti Definition of Done (bagian 10). Kartu yang belum memenuhinya di akhir sprint kembali ke Product backlog.

### Sprint 3

**Tanggal:** 1 Desember 2026 (satu hari).

**Sprint goal:** Satu laporan bisa dijalani sampai tuntas dengan data backend. Sarpras menetapkan urgensi final dan menulis tindak lanjut dari antrean di desktop. Mahasiswa melihat foto dan riwayat tindak lanjut, mengubah atau menghapus laporannya selama Menunggu, lalu menutupnya setelah Selesai. Semua ini berjalan di atas skema database yang sudah dirapikan dan dibekukan.

**Sprint backlog** (kartu fitur dan kartu teknis):

| Kartu | Pekerjaan | Selesai bila |
| --- | --- | --- |
| #4 | R-04 Ubah atau hapus laporan sendiri saat Menunggu | Tombol "Ubah" dan "Hapus" hanya tampil untuk laporan milik NIM sendiri yang berstatus Menunggu; laporan Diproses tidak menampilkannya; hapus meminta konfirmasi, lalu laporan hilang dari daftar dan `GET /laporan/{id}` mengembalikan 404. |
| #9 | R-09 Detail laporan: foto dan riwayat tindak lanjut | Detail menampilkan foto, deskripsi, status, urgensi, jumlah dukungan, dan tindak lanjut terurut tanggal; laporan tanpa tindak lanjut menampilkan "Belum ada tindak lanjut"; foto bisa dibuka penuh dan tombol kembali mengembalikan posisi daftar. |
| #10 | R-10 Antrean prioritas sarpras dan tindak lanjut | Antrean terurut Mendesak, Sedang, Rendah, lalu yang paling lama menunggu; urgensi final tersimpan dan laporan langsung pindah posisi tanpa reload; tindak lanjut dengan catatan kosong ditolak dengan "Catatan tindak lanjut wajib diisi". |
| #11 | R-11 Kabar status dan tutup laporan sendiri | Laporan yang menjadi Selesai muncul di "Kabar" dengan status dan tanggal perubahan; "Tutup laporan" hanya aktif untuk laporan milik NIM sendiri yang Selesai; setelah ditutup status menjadi Ditutup, laporan hilang dari daftar terbuka, dan tombol tidak bisa ditekan lagi. |
| #20 | S3-01 Rapikan dan bekukan skema database | Kolom `foto_url` dihapus (API menghitungnya dari foto, sehingga `PUT` tidak lagi mengosongkannya); CHECK pada `status`, `urgensi`, `status_kelayakan`; index dan `ON DELETE CASCADE` pada kedua FK; `status_kelayakan` `ada_laporan_terbuka` dihitung dari laporan yang belum Ditutup; Neon diisi ulang lewat seed; `pytest` dan `flutter test` lulus; skema tidak berubah lagi tanpa kartu baru. |

Setiap kartu mengikuti Definition of Done (bagian 10). Kartu yang belum memenuhinya di akhir sprint kembali ke Product backlog.

### Sprint 4

**Tanggal:** 9 Desember 2026 (satu hari).

**Sprint goal:** Mahasiswa tidak kehilangan filter dan ruang aktif saat berpindah layar, dan tetap bisa membuka daftar terakhir serta membuat laporan saat luring. Tamu melihat status ruang lewat web publik tanpa instalasi, dan sarpras punya rekap per gedung serta QR pintu yang siap dicetak. Backend live selalu menjalankan `main` terbaru, dan setiap perubahan dicek otomatis.

**Sprint backlog** (kartu fitur dan kartu teknis):

| Kartu | Pekerjaan | Selesai bila |
| --- | --- | --- |
| #6 | R-06 Filter dan ruang aktif bertahan lintas layar | Filter `Menunggu` yang dipilih di Daftar masih terpilih setelah membuka Detail lalu kembali; ruang aktif hasil pindai QR sama di Daftar dan Detail Ruang sampai QR lain dipindai atau "Semua ruang" ditekan; filter tanpa hasil menampilkan "Tidak ada laporan untuk filter ini". |
| #8 | R-08 Daftar luring dan antrean laporan tertunda | Setelah daftar pernah dimuat, membuka aplikasi tanpa jaringan menampilkan daftar terakhir berlabel "Luring - data terakhir"; laporan yang dibuat saat luring masuk antrean "Menunggu dikirim" dan terkirim paling lambat 10 detik setelah jaringan kembali; laporan yang gagal tetap di antrean dengan pesan error, tidak hilang dan tidak terduplikasi saat dicoba lagi. |
| #12 | R-12 Web publik baca-saja status ruang | Halaman web publik terbuka tanpa login dan menampilkan status kelayakan ruang serta laporan yang belum Ditutup; tidak ada tombol tambah, ubah, hapus, atau dukungan; `?ruang=VL+5J` hanya menampilkan laporan `VL 5J`, dan kode ruang yang tidak dikenal menampilkan "Ruang tidak ditemukan". |
| #13 | R-13 Rekap per gedung dan cetak QR pintu | Rekap menampilkan jumlah laporan terbuka per gedung dan bisa disaring per status; "Cetak QR" menghasilkan satu halaman per ruang berisi kode ruang dan QR-nya; mencetak tanpa ruang terpilih menampilkan "Pilih ruang atau gedung terlebih dahulu". |
| #27 | S4-01 Deploy otomatis backend dan CI | GitHub Actions menjalankan `flutter analyze`, `flutter test`, dan `python -m pytest` pada setiap pull request dan push ke `main`, dan langkah yang gagal membuat run gagal; run pertama di `main` lulus; push ke `main` yang lulus CI ter-deploy ke Render tanpa langkah manual. |

Setiap kartu mengikuti Definition of Done (bagian 10). Kartu yang belum memenuhinya di akhir sprint kembali ke Product backlog.

## 9. Draf Bentuk API

Dua jenis data yang berelasi: **Ruang** (1) -> **Laporan** (banyak). Satu ruang punya banyak laporan; setiap laporan menunjuk satu ruang lewat `ruang`.

Nama field JSON memakai snake_case (`jadwal_pakai`), model Dart memakai camelCase (`jadwalPakai`). Nilai tetap: `status` = Menunggu | Diproses | Selesai | Ditutup; `urgensi` = Rendah | Sedang | Mendesak; `status_kelayakan` = layak | ada_laporan_terbuka | tidak_layak.

Contoh JSON satu ruang:

```json
{
  "kode": "VL 4A",
  "gedung": "Gedung V",
  "jadwal_pakai": "Senin 08.00-09.40; Rabu 13.00-14.40",
  "status_kelayakan": "ada_laporan_terbuka"
}
```

Contoh JSON satu laporan:

```json
{
  "id": 12,
  "ruang": "VL 4A",
  "judul": "LCD proyektor tidak bisa dimatikan",
  "deskripsi": "Tombol power tidak merespons sejak kuliah pertama.",
  "foto_url": "/foto/12.jpg",
  "status": "Menunggu",
  "urgensi": "Mendesak",
  "nim_pelapor": "243401009",
  "dukungan": 7,
  "dibuat_pada": "2026-10-24T09:15:00+07:00"
}
```

Tiga endpoint pertama:

| Endpoint | Kegunaan | Contoh respons |
| --- | --- | --- |
| `GET /laporan` | Daftar semua laporan | `[{"id": 12, "ruang": "VL 4A", "status": "Menunggu"}]` |
| `POST /laporan` | Membuat laporan baru | `{"id": 13, "ruang": "VL 4A", "status": "Menunggu"}` |
| `GET /laporan/{id}` | Satu laporan lengkap | JSON laporan di atas |

## 10. Definition of Done

Sebuah kartu fitur boleh dipindah ke **Selesai** hanya bila semua syarat ini terpenuhi:

1. Semua acceptance criteria kartu sudah dicek dan terpenuhi.
2. Kodenya sudah di branch `main` lewat commit yang menyebut nomor kartu.
3. `flutter analyze` tidak menunjukkan error.
4. Fiturnya berjalan di Android emulator dan platform lain yang disebut kartunya.
5. Satu orang selain pembuatnya sudah mencobanya (mode individu: teman dari kelompok lain, atau dicoba saat sprint review) dan dicatat di kartu.

Tambahan kelompok: `flutter test` lulus tanpa kegagalan.

Kartu rancangan boleh ke **Selesai** bila dokumennya tersimpan di `docs/`, link-nya tertulis di kartu, dan satu orang lain sudah membacanya. Kartu yang belum memenuhi semua syarat tidak boleh ke **Selesai**; di akhir sprint kartu yang belum selesai kembali ke **Product backlog**.
