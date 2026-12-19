# Changelog

Semua perubahan penting pada rilis PantauBusway dicatat di dokumen ini.
Format tanggal: `YYYY-MM-DD`. Urutan: terlama → terbaru.

## [1.0.0+1] - 2026-12-19

Rilis publik pertama PantauBusway (sebelumnya ETLE Smart Detection).

### Ditambahkan

- Branding **PantauBusway** pada splash, login, dashboard, statistik, profil, dan label Android.
- Live Monitoring berbasis simulasi video dengan tiga kamera: Sudirman, Thamrin, dan Slipi.
- Dataset simulasi YOLO offline (676 sample, 8.371 bounding box, 18 event pelanggaran dari Kamera Slipi).
- Overlay ROI, bounding box kendaraan, label kelas, metrik live, dan banner indikasi pelanggaran.
- Editor ROI manual di aplikasi (geser titik, tambah/hapus titik, geser poligon, reset, simpan).
- Penyimpanan override ROI per kamera via `SharedPreferences`.
- Dukungan crop tampilan 16:9 untuk kamera Slipi (portrait).
- Halaman detail pelanggaran dengan snapshot bukti dan overlay box.
- Tooling `tool/precompute_yolo_demo.py` dan `tool/setup_roi.py`.
- Platform web (`web/`) untuk pengujian di Chrome.
- Tombol **Isi otomatis** kredensial demo di layar login.

### Diubah

- Alur login dan pemulihan sesi kini membuka tab **Live Monitoring** sebagai tab awal.
- Data pelanggaran dan notifikasi memakai dataset simulasi dinamis, bukan data statis.
- Bounding box bus berwarna kuning dan tidak dihitung sebagai pelanggaran.
- Metrik live menjadi lima kartu adaptif: Terdeteksi, Motor, Roda 4, Bus, Indikasi.
- Navigasi dan komponen UI disesuaikan untuk merek PantauBusway.

### Diperbaiki

- Overflow tombol pada layar sempit (`AppButton`).
- `notifyListeners()` saat fase build ketika tab Live pertama kali diaktifkan.
- Parsing field crop tampilan pada dataset simulasi lama.

### Catatan Teknis

- Package: `com.etle.etle_smart_detection`
- Versi: `1.0.0` (versionCode `1`)
- Min SDK: 24 (Android 7.0), Target SDK: 36
- Signing: debug key (belum keystore release)
- Verifikasi: `flutter analyze` bersih, 21 test lulus
