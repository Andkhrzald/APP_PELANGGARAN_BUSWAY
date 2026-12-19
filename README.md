# PantauBusway

Aplikasi Flutter untuk simulasi pemantauan jalur busway: menampilkan video demo dengan overlay deteksi kendaraan, area ROI, metrik live, data pelanggaran, statistik, dan notifikasi.

> Nama package/internal project tetap `etle_smart_detection` (`com.etle.etle_smart_detection`).

## Fitur

- **Live Monitoring simulasi** untuk kamera Sudirman, Thamrin, dan Slipi.
- Overlay ROI, bounding box kendaraan, label kelas, metrik live, dan indikasi pelanggaran.
- Editor ROI di aplikasi (geser/tambah/hapus titik, reset, simpan per kamera).
- Crop tampilan 16:9 untuk kamera Slipi (video portrait).
- Data pelanggaran dengan snapshot bukti dan halaman detail.
- Dashboard, statistik, notifikasi, pengaturan, dan profil.
- Dukungan platform Android dan web.

## Kredensial Demo

- Email: `petugas@pantaubusway.id`
- Password: `etle12345`
- Tersedia tombol **Isi otomatis** di layar login.

## Rilis APK

Arsip rilis tersusun kronologis (terlama → terbaru) di folder [`releases/`](releases/README.md).

- Indeks rilis: [`releases/README.md`](releases/README.md)
- Rilis terbaru: [`releases/LATEST.txt`](releases/LATEST.txt)
- Riwayat perubahan: [`releases/CHANGELOG.md`](releases/CHANGELOG.md)
- Verifikasi checksum: [`releases/SHA256SUMS.txt`](releases/SHA256SUMS.txt)

Lokasi APK hasil build lokal: `build/app/outputs/flutter-apk/app-release.apk`.

## Menjalankan Proyek

Prasyarat: Flutter 3.47.x / Dart 3.13.x.

```bash
flutter pub get
flutter run
```

Menjalankan di web:

```bash
flutter run -d chrome
```

## Build Release

```bash
flutter analyze
flutter test
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

## Verifikasi

```bash
flutter analyze
flutter test
```

## Struktur Proyek

```
lib/
├── core/          # konstanta, router, util
├── models/        # model data & simulasi
├── providers/     # state management (Provider)
├── screens/       # halaman aplikasi
├── services/      # service & data mock/demo
├── widgets/       # komponen UI
└── main.dart
assets/
├── demo/          # dataset simulasi & snapshot
├── fonts/
└── videos/        # video demo kamera
roi/               # konfigurasi & preview ROI
tool/              # script precompute YOLO & editor ROI
releases/          # arsip rilis APK (dokumen, checksum, manifest)
test/              # unit & widget test
```

## Catatan

- Konten video dan pelanggaran adalah simulasi/demo, bukan CCTV aktual.
- APK release saat ini ditandatangani dengan debug key; siapkan keystore release untuk distribusi publik.
