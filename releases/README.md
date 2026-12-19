# PantauBusway Releases

Folder ini berisi arsip rilis APK PantauBusway yang disusun secara kronologis dari versi terlama ke terbaru.

## Daftar Rilis (Terlama → Terbaru)

| No | Versi | Build | Tanggal Rilis | Ukuran | APK | Status |
|----|-------|-------|---------------|--------|-----|--------|
| 1 | 1.0.0 | 1 | 19 Des 2026 | 105,7 MB | [`v1.0.0+1/PantauBusway-v1.0.0+1-release.apk`](v1.0.0+1/PantauBusway-v1.0.0+1-release.apk) | Terbaru |

Rilis terbaru ditandai juga di [`LATEST.txt`](LATEST.txt).

## Struktur Folder

```
releases/
├── README.md              # indeks rilis (dokumen ini)
├── CHANGELOG.md           # riwayat perubahan per versi
├── LATEST.txt             # menunjuk rilis terbaru
├── SHA256SUMS.txt         # checksum SHA-256 semua APK
├── manifest.json          # metadata terstruktur seluruh rilis
└── v1.0.0+1/
    ├── PantauBusway-v1.0.0+1-release.apk
    ├── metadata.json
    ├── output-metadata.json
    └── release-notes.md
```

Setiap rilis baru mendapat folder sendiri dengan pola `v<versionName>+<buildNumber>/`, sehingga urutan folder mencerminkan urutan rilis.

## Informasi Rilis Terbaru

- **Nama aplikasi:** PantauBusway
- **Package:** `com.etle.etle_smart_detection`
- **Versi:** `1.0.0+1` (`versionName` 1.0.0, `versionCode` 1)
- **APK:** `v1.0.0+1/PantauBusway-v1.0.0+1-release.apk`
- **Ukuran:** 110.832.644 byte (105,7 MiB)
- **SHA-256:** `1938255850e34ebf44fabf792d5769f86730681ac542de571558fd82072144a4`
- **Android minimum:** API 24 (Android 7.0)
- **Target SDK:** API 36
- **Tanggal build:** 19 Desember 2026

Detail fitur ada di [`v1.0.0+1/release-notes.md`](v1.0.0+1/release-notes.md).

## Cara Instalasi

1. Salin APK ke perangkat Android (Android 7.0+).
2. Aktifkan **Install unknown apps** untuk file manager/browser yang dipakai.
3. Buka APK dan ikuti proses instalasi.
4. Jalankan aplikasi **PantauBusway**.
5. Login dengan kredensial demo:
   - Email: `petugas@pantaubusway.id`
   - Password: `etle12345`

Atau melalui ADB:

```bash
adb install -r "releases/v1.0.0+1/PantauBusway-v1.0.0+1-release.apk"
```

## Verifikasi Integritas

Dari folder `releases/`:

```bash
sha256sum -c SHA256SUMS.txt
```

Di PowerShell:

```powershell
Get-FileHash "releases\v1.0.0+1\PantauBusway-v1.0.0+1-release.apk" -Algorithm SHA256
```

Bandingkan hasilnya dengan nilai di `SHA256SUMS.txt` atau `manifest.json`.

## Catatan

- File `.apk` di folder ini **tidak di-commit ke git** (lihat `.gitignore`); hanya dokumentasi, checksum, dan manifest yang dilacak.
- APK release saat ini ditandatangani dengan debug key bawaan Flutter. Untuk distribusi publik ke Play Store, siapkan keystore release terlebih dahulu.
- Build ulang dari source:

  ```bash
  flutter analyze
  flutter test
  flutter build apk --release
  ```
