# Catatan Update Proyek Mobile - PantauBusway

Dokumen ini merangkum perubahan yang sudah dilakukan di `C:\mobile_programing` dan menjadi acuan untuk melanjutkan sesi opencode di folder tersebut.

## Konteks Proyek

- Proyek: aplikasi Flutter **PantauBusway** (nama package tetap `etle_smart_detection`, applicationId `com.etle.etle_smart_detection`).
- Working directory: `C:\mobile_programing`.
- Sumber data YOLO offline: `C:\Pengolahan Citra`.
- Model: `C:\Pengolahan Citra\models\yolov8n.pt`.
- Video sumber:
  - Sudirman: `C:\Pengolahan Citra\video\JalanSiang.mp4` -> disalin ke `assets/videos/sudirman.mp4`.
  - Thamrin: `C:\Users\Andkhrzal_\Downloads\JalurSiang2.mp4` -> disalin ke `assets/videos/thamrin.mp4`.
  - Slipi: `assets/videos/slipi.mp4` (sudah tersedia di workspace; portrait 720x1280, 84,7 detik, ~59,99 fps; tidak disalin ulang).
- Environment: Flutter `3.38.5-stable`, Android SDK di `C:\Users\Andkhrzal_\AppData\Local\Android\Sdk`.

## Ringkasan Perubahan

### 1. Branding dan Tampilan Aplikasi

- Branding diubah dari ETLE menjadi **PantauBusway**:
  - `lib/core/constants/app_strings.dart`
  - `lib/widgets/app_logo.dart`
  - `lib/screens/auth/login_screen.dart`
  - `lib/screens/splash/splash_screen.dart`
  - `lib/screens/dashboard/dashboard_screen.dart`
  - `lib/screens/statistics/statistics_screen.dart`
  - `lib/screens/profile/profile_screen.dart`
- Label Android di `android/app/src/main/AndroidManifest.xml` menjadi `PantauBusway`.
- Kredensial demo:
  - Email: `petugas@pantaubusway.id`
  - Password: `etle12345`
  - Login memiliki tombol **Isi otomatis**.
- Setelah login/sesi dipulihkan, tab awal adalah **Live Monitoring** (index `1`), bukan Home.
- `pubspec.yaml`: deskripsi proyek diperbarui dan menambahkan dependency `video_player: ^2.14.1`.

### 2. Live Monitoring Simulasi Video

- Menambahkan model dan loader dataset:
  - `lib/models/simulation_model.dart`
  - `lib/services/demo/demo_repository.dart`
- `lib/main.dart` dan `lib/app.dart`: memuat dataset simulasi sebelum `runApp` dan meng-inject data ke aplikasi.
- Monitoring service/provider diubah dari data mock/sintetis menjadi dataset simulasi:
  - `lib/services/monitoring_service.dart`
  - `lib/services/mock/mock_monitoring_service.dart`
  - `lib/providers/monitoring_provider.dart`
- Widget baru `lib/widgets/simulation_video_feed.dart`:
  - Memutar video asset (`video_player`) dengan autoplay, muted, looping, pause saat tab tidak aktif.
  - Overlay ROI kuning, bounding box kendaraan, label kelas (`MOBIL`, `MOTOR`, `TRUK`, `BUS`, dll.).
  - Overlay event pelanggaran dan tombol **Lihat** menuju detail pelanggaran.
  - Mini metrics dan info kamera.
  - Label mode `SIMULASI` dan disclaimer video demo bukan CCTV aktual.
- `lib/screens/monitoring/live_monitoring_screen.dart`: header baru, pemilihan kamera Sudirman/Thamrin, tombol alert menuju detail, mode simulasi.
- `lib/providers/violation_provider.dart`: menambahkan `findById()` untuk membuka detail dari alert.
- `lib/providers/app_provider.dart`: navigasi login/logout disesuaikan dengan tab Live.

### 3. Data Simulasi dan Precompute YOLO

- Script `tool/precompute_yolo_demo.py`:
  - Menjalankan YOLO pada frame video (5 fps sampling) tanpa MOG2/morfologi.
  - Menghitung pelanggaran untuk kelas `car`, `motorcycle`, `truck` yang titik tengahnya berada di dalam ROI; `bus` bukan pelanggaran.
  - Memetakan `truck`/`bus` ke `VehicleType.car` di Flutter, sedangkan label overlay tetap memakai nama kelas asli.
  - Menyimpan snapshot frame mentah ke `assets/demo/snapshots/`.
  - Mengganti snapshot jika confidence event yang sama lebih tinggi.
  - Menghapus snapshot stale sebelum generate ulang.
  - Menyimpan koordinat ROI ke `assets/demo/simulation_data.json`.
- Hasil generate terakhir (setelah kamera Slipi):
  - 676 sample: Sudirman 127, Thamrin 125, Slipi 424.
  - 8.371 bounding box total.
  - 18 event pelanggaran, semuanya dari Kamera Slipi: 13 `car`, 2 `motorcycle`, 3 `truck`; Sudirman dan Thamrin tetap 0 event.
  - 18 snapshot Slipi (2,21 MB); `assets/demo/simulation_data.json` sekitar 2.828.559 byte (~2,7 MB).
  - Kamera: `CAM-SUDIRMAN-01` (768x432), `CAM-THAMRIN-02` (768x432), `CAM-SLIPI-03` (720x1280 dengan crop tampilan 16:9).
- Event ID: `ETLE-2026-0001` sampai `ETLE-2026-0018` (semua Slipi).
- Event dimuat dengan status `pending`; waktu kejadian disebar 2 menit ke belakang per event.

### 4. Editor ROI Manual (Baru)

- File baru: `tool/setup_roi.py`.
- Fungsi:
  - Membuka frame video kamera di jendela OpenCV.
  - Pengguna menggambar poligon ROI manual.
  - Kontrol:
    - Klik kiri: tambah titik.
    - `Backspace` / `B`: hapus titik terakhir.
    - `R`: reset titik.
    - `Enter` / `Space`: simpan.
    - `Esc`: batal.
  - ROI lama ditampilkan sebagai garis oranye tipis sebagai referensi.
  - Menyimpan koordinat ternormalisasi `[0..1]` ke:
    - `roi/sudirman.json`
    - `roi/thamrin.json`
  - Menyimpan preview ke:
    - `roi/preview_sudirman.jpg`
    - `roi/preview_thamrin.jpg`
  - Format JSON:
    ```json
    {
      "camera": "SUDIRMAN",
      "source": "assets/videos/sudirman.mp4",
      "frame": 0,
      "width": 768,
      "height": 432,
      "points": [[0.60, 0.46], [0.68, 0.46]]
    }
    ```
  - Validasi minimal 3 titik, area poligon tidak nol, dan koordinat 0..1.
- Integrasi ke `tool/precompute_yolo_demo.py`:
  - `load_roi()` membaca `roi/sudirman.json` atau `roi/thamrin.json` jika tersedia.
  - Jika file ROI belum ada, memakai ROI inline bawaan sebagai fallback.
  - Jika file ROI ada tetapi tidak valid, script menolak dengan `ValueError`.
  - Script mencetak sumber ROI yang dipakai tiap kamera.
- Status saat ini: `roi/sudirman.json` dan `roi/thamrin.json` **sudah ada** dan dipakai oleh `precompute_yolo_demo.py`. ROI juga dapat dipindahkan langsung dari aplikasi melalui mode **Atur ROI** di Live Monitoring (lihat bagian 7).
- Catatan: editor ROI in-app hanya memengaruhi Live Monitoring. Agar event/snapshot di tab Data dan Statistik ikut berubah, tetap perlu menjalankan ulang `precompute_yolo_demo.py` atau menambah pembuatan event lokal di aplikasi.

### 5. Halaman Data, Detail, dan Komponen UI

- `lib/widgets/violation_card.dart`: thumbnail memakai snapshot hasil YOLO.
- `lib/widgets/detection_preview.dart`: dukungan `imageAsset`, label badge, fallback painter.
- `lib/screens/violations/violation_detail_screen.dart`: menampilkan snapshot bukti dan overlay box pada foto yang sama.
- `lib/widgets/app_button.dart`: label tombol dibungkus `Flexible` + ellipsis untuk mencegah overflow.
- `lib/services/mock/mock_data.dart`, `mock_violation_service.dart`, `mock_notification_service.dart`: data statis lama dihapus/disesuaikan; notifikasi memakai jumlah event dinamis.
- `test/widget_test.dart`: 3 widget test diperbarui untuk branding, alur login -> Live -> Home -> Data, dan detail snapshot.

### 6. Platform Web dan Tooling

- Folder `web/` dibuat dengan `flutter create --platforms=web .`.
- File hasil `flutter create` yang ikut berubah:
  - `.metadata`
  - `analysis_options.yaml`
  - `web/` (baru)
- Aplikasi sudah berhasil dibuka di Chrome melalui `flutter run -d chrome`.
- Tiga widget test lulus setelah perbaikan `AppButton`; `flutter analyze` terakhir bersih.
- APK lama di `build/app/outputs/flutter-apk/app-debug.apk` (Dec 18 18:29) belum mencakup perubahan final dan perlu di-build ulang.

### 7. Bus Kuning dan Editor ROI In-App (Update Terbaru)

- Bounding box bus (`className == 'bus'`) kini berwarna **kuning** (`AppColors.warning`) dengan label `BUS xx%`; bus tidak pernah dihitung pelanggaran.
- ROI digambar sebagai poligon kuning transparan; kotak merah menandai indikasi pelanggaran kendaraan non-bus (`car`, `motorcycle`, `truck`) di dalam ROI.
- `lib/models/simulation_model.dart`:
  - `isPointInPolygon`, `polygonArea`, `isValidRoi` (titik di tepi dianggap di dalam).
  - `SimulationBox.evaluateRoi(roi)` dan `SimulationCamera.boxesAt(positionMs, roi)` untuk menghitung ulang `inRoi`/`violation` dari box precomputed tanpa YOLO.
- `lib/providers/roi_provider.dart` (baru): menyimpan override ROI per kamera di `SharedPreferences` (`roi_overrides_v1`), dengan `roiFor`, `saveRoi`, `resetRoi`; fallback ke ROI default asset.
- `lib/widgets/roi_editor_layer.dart` (baru): layer edit ROI di atas video (geser titik, geser seluruh poligon, ketuk garis untuk menambah titik, pilih/hapus titik).
- Live Monitoring (`lib/screens/monitoring/live_monitoring_screen.dart`):
  - Tombol **Atur ROI** di atas video; panel editor menampilkan instruksi, **Reset default**, **Hapus titik**, **Batal**, **Simpan ROI**.
  - Video dijeda sementara saat mengedit lalu dilanjutkan sesuai status sebelumnya; perpindahan kamera dikunci selama edit.
  - Draft ROI langsung menghitung ulang overlay, metrik, dan banner indikasi secara real-time.
- `lib/widgets/simulation_video_feed.dart`:
  - Menerima ROI efektif/draft dan mode edit; menyembunyikan tombol Lihat jika box hasil hitung ulang tidak punya `eventId`.
  - Metrik live menjadi 5 kartu (grid adaptif): **Terdeteksi**, **Motor**, **Roda 4** (tanpa bus), **Bus**, **Indikasi**.
  - Keterangan tambahan saat bus berada di dalam ROI: bus tidak dihitung sebagai pelanggaran.
- Batasan: tab Data Pelanggaran, Dashboard, Statistik, dan Notifikasi tetap memakai `events` precompute. Dataset saat ini berisi 676 sample, 3 kamera, dan 18 event (semua dari Slipi); Sudirman/Thamrin masih 0 event karena ROI-nya hanya mengenai lajur bus.
- Verifikasi saat section ini ditulis: `flutter analyze` bersih, `flutter test` lulus 18 test (termasuk `test/roi_test.dart`), APK release dibuild ulang ke `build/app/outputs/flutter-apk/app-release.apk` (59.8 MB).
- Pembersihan file tidak terpakai: `flutter_01.png` (screenshot login lama), `lib/models/detection_model.dart`, `lib/core/constants/app_spacing.dart`, dan `tool/__pycache__/`. Tidak ada kode runtime yang diubah; `flutter analyze` dan 18 test tetap lulus.

### 8. Kamera Ketiga Slipi, Crop 16:9, dan ROI Pengguna (Update Terbaru)

- `assets/videos/slipi.mp4` dipakai sebagai kamera ketiga `CAM-SLIPI-03` (`Kamera Slipi`, `Simulasi - Jl. Slipi`).
- `tool/precompute_yolo_demo.py`:
  - Menambah entri Slipi; `source` sudah berada di `assets/videos/slipi.mp4`, sehingga copy dilewati bila source dan target sama (`source.resolve() == target_video.resolve()`). Kamera lama tidak berubah.
  - Menambah fallback `SLIPI_ROI` dan konfigurasi crop tampilan; output JSON berisi `displayCropTop: 0.491797` dan `displayCropHeight: 0.316406` (pita 16:9 y 0.492..0.808).
- `tool/setup_roi.py`:
  - Menambah entri `SLIPI`; CLI mendukung `--camera SLIPI`; `--all` kini memproses ketiga kamera.
  - Saat menggambar ROI Slipi, ditampilkan panduan pita 16:9 (bagian gelap di luar pita tidak terlihat di kartu video).
  - Pengguna menggambar ROI sendiri lewat tool ini; hasilnya `roi/slipi.json` (4 titik) dan `roi/preview_slipi.jpg`.
  - ROI yang digambar pengguna mencakup lajur kiri-tengah (sekitar x 0.36..0.64, y 0.538..0.751); precompute menghasilkan **18 event** (13 mobil, 2 motor, 3 truk). Jika ingin lebih banyak, gambar ROI lebih lebar dan jalankan ulang precompute.
- Flutter:
  - `lib/models/simulation_model.dart`: field opsional `displayCropTop`/`displayCropHeight` (default 0/1), getter `displayAspectRatio`, `displayVerticalAlignment`, helper `toViewPoint()`/`toSourcePoint()`, dan parsing dari JSON. Kamera lama tetap memakai rasio native.
  - `lib/widgets/simulation_video_feed.dart`: untuk kamera bercrop, video dirender dengan `ClipRect` + `FittedBox(fit: BoxFit.fitWidth)` dan alignment vertikal agar kartu tetap 16:9; overlay box/ROI ditransformasi ke koordinat tampilan; editor ROI memproyeksikan titik ke tampilan dan menyimpan kembali ke koordinat source; loading memakai rasio tampilan. Snapshot pelanggaran tetap frame portrait penuh.
  - `lib/services/mock/mock_data.dart`: menambah `CAM-SLIPI-03` di daftar kamera Dashboard dan pesan notifikasi “Tiga video simulasi berhasil dimuat: Sudirman, Thamrin, dan Slipi.”
- Test:
  - `test/roi_test.dart` menambah test viewport crop 16:9 (rasio native, pemetaan bolak-balik, parsing JSON).
  - `test/widget_test.dart` memastikan chip `Sudirman`, `Thamrin`, dan `Slipi` tampil di Live Monitoring.
  - Verifikasi terbaru: `flutter analyze` bersih, `flutter test` lulus **21 test**.
- Pemeriksaan runtime error di Chrome setelah full reload:
  - Dataset tampil 3/3 kamera aktif, 18 pelanggaran; Live → Slipi menampilkan crop 16:9 dan overlay dengan benar; Data menampilkan ETLE-2026-0014 s.d. 0018.
  - `TypeError: null is not a subtype of double` tidak muncul lagi setelah full reload. Penyebab paling mungkin adalah state hot reload lama yang masih memegang instance `SimulationCamera` sebelum field crop baru ada.
  - `lib/screens/monitoring/live_monitoring_screen.dart`: `_monitoring.start()` di `didUpdateWidget` dijadwalkan lewat `addPostFrameCallback` (dengan cek `mounted && widget.active`) agar `notifyListeners()` tidak dipanggil saat fase build ketika tab Live pertama kali diaktifkan.
- **APK belum dibuild ulang** setelah perubahan Slipi ini (sesuai permintaan pengguna: jangan build APK dahulu). Build release dilakukan setelah pengguna menyetujui hasil verifikasi.

## Daftar File Utama yang Berubah

### File baru

- `tool/precompute_yolo_demo.py`
- `tool/setup_roi.py`
- `assets/videos/` (video demo)
- `assets/demo/simulation_data.json`
- `assets/demo/snapshots/` (18 snapshot Slipi)
- `roi/slipi.json` dan `roi/preview_slipi.jpg`
- `lib/models/simulation_model.dart`
- `lib/services/demo/demo_repository.dart`
- `lib/widgets/simulation_video_feed.dart`
- `lib/providers/roi_provider.dart`
- `lib/widgets/roi_editor_layer.dart`
- `test/roi_test.dart`
- `web/`
- `CATATAN_UPDATE.md` (dokumen ini)

### File diubah

- `.metadata`
- `analysis_options.yaml`
- `android/app/src/main/AndroidManifest.xml`
- `lib/app.dart`
- `lib/main.dart`
- `lib/core/constants/app_strings.dart`
- `lib/providers/app_provider.dart`
- `lib/providers/monitoring_provider.dart`
- `lib/providers/violation_provider.dart`
- `lib/screens/auth/login_screen.dart`
- `lib/screens/dashboard/dashboard_screen.dart`
- `lib/screens/monitoring/live_monitoring_screen.dart`
- `lib/screens/profile/profile_screen.dart`
- `lib/screens/splash/splash_screen.dart`
- `lib/screens/statistics/statistics_screen.dart`
- `lib/screens/violations/violation_detail_screen.dart`
- `lib/services/mock/mock_data.dart`
- `lib/services/mock/mock_monitoring_service.dart`
- `lib/services/mock/mock_notification_service.dart`
- `lib/services/mock/mock_violation_service.dart`
- `lib/services/monitoring_service.dart`
- `lib/widgets/app_button.dart`
- `lib/widgets/app_logo.dart`
- `lib/widgets/detection_preview.dart`
- `lib/widgets/violation_card.dart`
- `pubspec.yaml`
- `pubspec.lock`
- `test/widget_test.dart`

Catatan: `DOKUMENTASI.md` sudah ada sebelumnya dan belum diperbarui dengan perubahan terbaru.

## Perintah Penting

### Menggambar ROI manual

```bash
cd /c/mobile_programing

# satu kamera
python tool/setup_roi.py --camera SUDIRMAN
python tool/setup_roi.py --camera THAMRIN
python tool/setup_roi.py --camera SLIPI

# ketiga kamera berurutan
python tool/setup_roi.py --all

# cek status file ROI tanpa membuka editor
python tool/setup_roi.py --list

# frame acuan tertentu (0-based)
python tool/setup_roi.py --camera SUDIRMAN --frame 30
```

### Regenerate data setelah ROI diubah

```bash
cd /c/mobile_programing
python tool/precompute_yolo_demo.py
```

Output yang diperbarui:
- `assets/demo/simulation_data.json`
- `assets/demo/snapshots/*.jpg`
- `assets/videos/sudirman.mp4` dan `assets/videos/thamrin.mp4` (dicopy ulang dari source); `assets/videos/slipi.mp4` dipakai di tempat.

### Menjalankan di Chrome

```bash
cd /c/mobile_programing
flutter pub get
flutter run -d chrome
```

Hentikan dengan `q` di terminal. Jangan menjalankan dua `flutter run` bersamaan.

### Update ke HP Android

Aktifkan Opsi Pengembang dan Debugging USB di HP, sambungkan kabel, lalu terima izin RSA.

```bash
cd /c/mobile_programing
flutter devices

ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
"$ADB" devices

# jalankan langsung ke HP
flutter run -d <DEVICE_ID>

# atau build lalu install manual
flutter build apk --debug
"$ADB" install -r build/app/outputs/flutter-apk/app-debug.apk
```

Jika muncul `INSTALL_FAILED_UPDATE_INCOMPATIBLE`:

```bash
"$ADB" uninstall com.etle.etle_smart_detection
"$ADB" install build/app/outputs/flutter-apk/app-debug.apk
```

Untuk release:

```bash
flutter build apk --release
"$ADB" install -r build/app/outputs/flutter-apk/app-release.apk
```

## Kendala yang Pernah Terjadi

- Flutter startup lock (`Waiting for another flutter command to release the startup lock...`) dapat terjadi karena VS Code Flutter extension menyalakan ulang daemon/language server setelah `taskkill`.
- Solusi: hentikan terminal `flutter run` lama dengan `q`, tutup VS Code bila perlu, lalu jalankan satu perintah Flutter saja dari Git Bash baru.
- VS Code Output panel `flutter initialization` bukan terminal untuk menjalankan `flutter create`/`flutter run`.

## Langkah Berikutnya

1. Verifikasi di aplikasi: chip `Slipi` di Live Monitoring, tampilan video portrait ter-crop 16:9, overlay box/ROI, banner indikasi, dan daftar 18 event di tab Data.
2. Jika jumlah pelanggaran Slipi ingin lebih banyak, gambar ROI yang lebih lebar lewat `python tool/setup_roi.py --camera SLIPI`, lalu jalankan ulang `python tool/precompute_yolo_demo.py`.
3. Jalankan `flutter analyze` dan `flutter test` setelah perubahan berikutnya.
4. Setelah pengguna menyetujui hasilnya, build APK release baru dan verifikasi di HP/emulator.
5. Perbarui `CATATAN_UPDATE.md` setelah build/verifikasi final.

## Instruksi untuk Sesi Opencode di `C:\mobile_programing`

Saat melanjutkan pekerjaan di folder ini, baca `CATATAN_UPDATE.md` terlebih dahulu. Fokus pekerjaan berikutnya adalah:

- Menyelesaikan/menguji editor ROI manual jika perlu perbaikan UI atau validasi.
- Mengevaluasi hasil kamera Slipi: ROI pengguna saat ini menghasilkan 18 event; sesuaikan ROI jika perlu lebih banyak.
- **Jangan build APK sebelum diminta pengguna**; setelah disetujui, build release dan verifikasi di aplikasi.
- Jangan mengubah `C:\Pengolahan Citra` kecuali diperlukan; semua perubahan aplikasi dan tool ROI mobile ada di `C:\mobile_programing`.
