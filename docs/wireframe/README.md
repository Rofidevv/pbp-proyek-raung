# Wireframe LaporFas

Sketsa tata letak untuk sprint 2. Data diambil dari `lib/data_contoh.dart`. Batas lebar mengikuti layar adaptif: compact < 600 px, lebar >= 840 px.

## Pindai QR / Detail Ruang ([#15](https://github.com/Rofidevv/pbp-proyek-raung/issues/15))

| Compact (390 px) | Lebar (1024 px) |
| --- | --- |
| ![Pindai QR compact](pindai-qr-compact.svg) | ![Pindai QR lebar](pindai-qr-lebar.svg) |

- Daftar hanya memuat laporan ruang aktif yang belum Ditutup (R-01).
- QR tidak dikenali: pesan "Ruang tidak dikenali" dan tombol "Coba lagi" (R-01 AC3).
- Ruang tanpa laporan terbuka: "Belum ada laporan terbuka di ruang ini."
- "Saya juga mengalami" berubah menjadi "Sudah didukung" setelah ditekan; tekan ulang dari NIM yang sama memunculkan "Kamu sudah mendukung laporan ini" (R-03).

## Dasbor Sarpras ([#16](https://github.com/Rofidevv/pbp-proyek-raung/issues/16))

| Compact (390 px) | Lebar (1024 px) |
| --- | --- |
| ![Dasbor Sarpras compact](dasbor-sarpras-compact.svg) | ![Dasbor Sarpras lebar](dasbor-sarpras-lebar.svg) |

- Antrean diurutkan dari urgensi tertinggi, lalu laporan yang paling lama menunggu (R-10 AC1).
- Mengubah urgensi langsung memindahkan baris di antrean tanpa muat ulang (R-10 AC2).
- Di compact, "Tindak lanjut" membuka halaman penuh; di lebar, detail dan form tampil di panel kanan.
- "Cetak QR" menghasilkan satu halaman per ruang berisi kode ruang dan QR ke halaman ruang itu (R-13).
