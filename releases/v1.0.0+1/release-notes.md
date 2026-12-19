# PantauBusway v1.0.0+1

Rilis publik pertama aplikasi **PantauBusway** (sebelumnya ETLE Smart Detection) untuk simulasi pemantauan jalur busway.

## Informasi Rilis

| Item | Nilai |
|------|-------|
| Versi | 1.0.0+1 (versionName 1.0.0, versionCode 1) |
| Tanggal rilis | 19 Desember 2026 |
| Package | `com.etle.etle_smart_detection` |
| APK | `PantauBusway-v1.0.0+1-release.apk` |
| Ukuran | 110.832.644 byte (105,7 MiB) |
| SHA-256 | `1938255850e34ebf44fabf792d5769f86730681ac542de571558fd82072144a4` |
| Android minimum | API 24 (Android 7.0) |
| Target SDK | API 36 |
| Signing | Debug key (belum keystore release) |

## Fitur Utama

- **Live Monitoring simulasi** untuk tiga kamera: Sudirman, Thamrin, dan Slipi, lengkap dengan overlay ROI, bounding box, label kelas kendaraan, metrik live, dan banner indikasi pelanggaran.
- **Editor ROI di aplikasi** untuk menyesuaikan area pemantauan per kamera secara real-time.
- **Kamera Slipi** dengan video portrait dan crop tampilan 16:9.
- **Bus kuning** ditandai khusus dan tidak dihitung sebagai pelanggaran.
- **Data pelanggaran** dengan snapshot bukti dan halaman detail.
- **Dashboard, statistik, notifikasi, dan profil** dengan branding PantauBusway.
- **Kredensial demo** dengan tombol isi otomatis di layar login.

## Kredensial Demo

- Email: `petugas@pantaubusway.id`
- Password: `etle12345`

## Isi Paket

- `PantauBusway-v1.0.0+1-release.apk` — paket instalasi Android release.
- `metadata.json` — metadata rilis dan hasil verifikasi.
- `output-metadata.json` — metadata output Gradle.
- `release-notes.md` — catatan rilis ini.

## Instalasi

```bash
adb install -r "PantauBusway-v1.0.0+1-release.apk"
```

Atau salin APK ke perangkat Android, aktifkan izin pemasangan dari sumber tidak dikenal, lalu buka file APK.

## Verifikasi

```bash
sha256sum "PantauBusway-v1.0.0+1-release.apk"
# 1938255850e34ebf44fabf792d5769f86730681ac542de571558fd82072144a4
```

## Hasil Verifikasi Build

- `flutter analyze`: tidak ada issue.
- `flutter test`: 21 test lulus.
- APK dibuild ulang dari source terkini pada 19 Desember 2026.

## Keterbatasan

- Data pelanggaran dan snapshot berasal dari dataset simulasi offline (precompute YOLO), bukan CCTV aktual.
- Perubahan ROI di aplikasi hanya memengaruhi Live Monitoring sampai dataset precompute diperbarui.
- APK ditandatangani dengan debug key; siapkan keystore release sebelum distribusi publik.
