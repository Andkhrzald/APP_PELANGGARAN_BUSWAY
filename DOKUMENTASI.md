# DOKUMENTASI TEKNIS — ETLE Smart Detection

> **Traffic Violation Monitoring** — Prototype akademik Flutter untuk pemantauan indikasi pelanggaran jalur busway (ETLE).
> Dokumen ini menjelaskan logika alur aplikasi dan UI/UX pengguna sedetail mungkin, dengan referensi `file:baris` ke kode sumber.

---

## Daftar Isi

1. [Ringkasan Proyek](#1-ringkasan-proyek)
2. [Arsitektur & Alur Bootstrap](#2-arsitektur--alur-bootstrap)
3. [State Management (Provider)](#3-state-management-provider)
4. [Alur Navigasi & Routing](#4-alur-navigasi--routing)
5. [Alur Data & Logika Bisnis](#5-alur-data--logika-bisnis)
6. [UI/UX per Layar](#6-uiux-per-layar)
7. [Design System](#7-design-system)
8. [Katalog Widget](#8-katalog-widget)
9. [Model & Enum](#9-model--enum)
10. [Validasi & Pesan Error](#10-validasi--pesan-error)
11. [Flowchart](#11-flowchart)
12. [Temuan & Catatan Teknis](#12-temuan--catatan-teknis)

---

## 1. Ringkasan Proyek

### 1.1 Identitas

| Item | Nilai |
|---|---|
| Nama paket | `etle_smart_detection` |
| Deskripsi | ETLE Smart Detection — Traffic Violation Monitoring |
| Versi | `1.0.0+1` (`pubspec.yaml:19`) |
| SDK Dart | `^3.13.7` (`pubspec.yaml:22`) |
| Platform | Android/iOS (portrait-only), prototype akademik |
| Bahasa UI | Indonesia (seluruh copy, validasi, dan pesan error) |
| Mode data | **100% mock** — belum ada backend terhubung |

### 1.2 Dependensi (`pubspec.yaml:30-55`)

| Paket | Versi | Fungsi nyata di kode |
|---|---|---|
| `provider` | ^6.1.5+1 | State management — 6 `ChangeNotifierProvider` (`lib/app.dart:36-54`) |
| `fl_chart` | ^1.3.0 | Line chart tren pelanggaran + donat komposisi kendaraan |
| `flutter_dotenv` | ^6.0.1 | Load `.env` saat bootstrap (`lib/main.dart:14`) |
| `shared_preferences` | ^2.5.6 | Persist sesi login "Ingat saya" (`lib/services/mock/mock_auth_service.dart:32-38`) |
| `intl` | ^0.20.3 | Terdeclare, **namun tidak dipakai** — formatter tanggal manual (`lib/core/utils/date_formatter.dart`) |
| `http` | ^1.6.0 | Terdeclare, **belum dipakai** — placeholder untuk backend REST |
| `web_socket_channel` | ^3.0.3 | Terdeclare, **belum dipakai** — placeholder untuk stream monitoring |
| `google_fonts` | ^9.0.0 | Terdeclare, **tidak dipakai** — font Inter bundled lokal |
| `cupertino_icons` | ^1.0.8 | Ikon bawaan |
| Font lokal | — | Inter 400/500/600/700 (`assets/fonts/*.ttf`, `pubspec.yaml:71-81`) |
| Aset | — | `.env` di-bundle sebagai asset (`pubspec.yaml:68-69`) |

### 1.3 Struktur Folder

```
lib/
├── main.dart                     # Entry point: orientasi, load .env, runApp
├── app.dart                      # Root widget: DI service + MultiProvider + MaterialApp
├── core/
│   ├── config/app_config.dart    # Baca env: API_BASE_URL, WS_URL, USE_MOCK, MOCK_DELAY_MS
│   ├── constants/                # app_colors, app_radius, app_spacing, app_strings
│   ├── routes/                   # app_routes (daftar path), app_router (onGenerateRoute + transisi)
│   ├── theme/                    # app_theme (Material 3), app_typography (skala Inter)
│   └── utils/                    # validators, date_formatter, responsive
├── models/                       # 6 model data + enum (violation, user, detection, camera, notification, statistics)
├── providers/                    # 6 ChangeNotifier (app, dashboard, violation, monitoring, statistics, notification)
├── screens/
│   ├── splash/                   # SplashScreen (bootstrap + gate auth)
│   ├── auth/                     # LoginScreen
│   ├── main_shell.dart           # Shell IndexedStack + bottom nav
│   ├── dashboard/                # DashboardScreen
│   ├── monitoring/               # LiveMonitoringScreen
│   ├── violations/               # ViolationListScreen, ViolationDetailScreen
│   ├── statistics/               # StatisticsScreen
│   ├── notifications/            # NotificationScreen (push route)
│   └── profile/                  # ProfileScreen
├── services/
│   ├── *_service.dart            # 5 interface abstrak + ServiceException/AuthException
│   └── mock/                     # 5 implementasi Mock + mock_data.dart (generator)
└── widgets/                      # 14 widget reusable + charts/ (2 chart) + state_views.dart
test/widget_test.dart             # Test bawaan (default counter)
```

---

## 2. Arsitektur & Alur Bootstrap

### 2.1 Diagram Layer

```
┌──────────────────────────────────────────────────────────────┐
│  UI LAYER (screens/ + widgets/)                              │
│  Splash · Login · MainShell · Dashboard · Live · Violations  │
│  Statistics · Notifications · Profile                        │
└───────────────────────────┬──────────────────────────────────┘
                            │  watch / read / context.watch
┌───────────────────────────▼──────────────────────────────────┐
│  STATE LAYER (providers/)  — ChangeNotifier                  │
│  AppProvider · DashboardProvider · ViolationProvider         │
│  MonitoringProvider · StatisticsProvider · NotificationProvider│
└───────────────────────────┬──────────────────────────────────┘
                            │  konstruktor injection
┌───────────────────────────▼──────────────────────────────────┐
│  SERVICE LAYER (services/) — interface abstrak               │
│  AuthService · ViolationService · MonitoringService          │
│  StatisticsService · NotificationService + ServiceException  │
└───────────────────────────┬──────────────────────────────────┘
                            │  implementasi (hard-wired di app.dart)
┌───────────────────────────▼──────────────────────────────────┐
│  DATA LAYER (services/mock/) — simulasi in-memory            │
│  MockAuthService · MockViolationService · MockStatisticsService│
│  MockMonitoringService · MockNotificationService + MockData  │
└──────────────────────────────────────────────────────────────┘
```

### 2.2 Urutan Bootstrap

1. **`main()` — `lib/main.dart:7-19`**
   - `WidgetsFlutterBinding.ensureInitialized()` (`main.dart:8`)
   - Kunci orientasi **portraitUp + portraitDown** (`main.dart:9-12`)
   - Load `.env` dalam `try`; jika gagal → `dotenv.loadFromString(envString: '')` supaya app tidak crash (`main.dart:13-17`)
   - `runApp(const EtleApp())` (`main.dart:18`)

2. **`EtleApp` — `lib/app.dart:20-64`**
   - Instansiasi 5 service mock sebagai `late final` (`app.dart:28-32`):
     ```dart
     _authService        = MockAuthService();
     _violationService   = MockViolationService();          // 18 item, dibuat per-instance
     _statisticsService  = MockStatisticsService(_violationService); // ← berbagi list!
     _monitoringService  = MockMonitoringService();
     _notificationService= MockNotificationService();
     ```
   - `MultiProvider` dengan 6 provider (`app.dart:36-54`) — tiap provider menerima service-nya via konstruktor.
   - `MaterialApp` (`app.dart:55-61`): `initialRoute: /splash`, `onGenerateRoute: AppRouter.onGenerateRoute`, `theme: AppTheme.light`, `debugShowCheckedModeBanner: false`.

3. **Konfigurasi Env — `lib/core/config/app_config.dart`**

   | Key `.env` | Default | Getter | Dipakai? |
   |---|---|---|---|
   | `API_BASE_URL` | `http://10.0.2.2:8000` | `AppConfig.apiBaseUrl` (`:4-10`) | ❌ belum |
   | `WS_URL` | `ws://10.0.2.2:8000/ws/monitoring` | `AppConfig.websocketUrl` (`:12-18`) | ❌ belum |
   | `USE_MOCK` | `true` | `AppConfig.useMock` (`:20-23`) | ❌ belum (mock di-hardcode di `app.dart`) |
   | `MOCK_DELAY_MS` | `700` | `AppConfig.mockDelay` (`:25-28`) | ✅ dipakai 4 mock service |

   Helper `_env(key, fallback)` (`app_config.dart:30-34`) mengembalikan fallback bila dotenv belum ter-init; `_envBool` (`:36-39`) true hanya untuk `'true'`/`'1'` case-insensitive.

4. **Splash → gate auth** → lihat [§6.1](#61-splash-screen).

### 2.3 Prinsip Arsitektur

- **Dependency Injection manual**: service dibuat di `app.dart`, diinjeksi ke provider, provider diinjeksi ke screen via `context.watch/read`.
- **Separation of concerns**: screen hanya membaca state + memanggil aksi provider; provider hanya memanggil service; service hanya menghasilkan data.
- **Semua service bersifat abstrak** (`lib/services/*_service.dart`) sehingga penggantian mock → REST cukup mengganti instansiasi di `app.dart:28-32`.

---

## 3. State Management (Provider)

Semua provider adalah `ChangeNotifier` dengan pola seragam: field privat → getter → `notifyListeners()`, dan penanganan error berlapis:

```
catch (e on ServiceException) → _error = e.message        // pesan spesifik dari service
catch (_)                      → _error = '<pesan fallback Indonesia>'
finally                        → _isLoading = false; notifyListeners()
```

### 3.1 Ringkasan 6 Provider

| Provider | File | Service | State utama | Pemanggilan luar |
|---|---|---|---|---|
| `AppProvider` | `lib/providers/app_provider.dart` (111 baris) | `AuthService` | `AuthStatus`, `user`, `isLoading`, `error`, `tabIndex` | Splash, Login, MainShell, Dashboard, Profile |
| `DashboardProvider` | `lib/providers/dashboard_provider.dart` (37) | `StatisticsService` | `data`, `isLoading`, `error` | Dashboard, ViolationDetail (refresh) |
| `ViolationProvider` | `lib/providers/violation_provider.dart` (144) | `ViolationService` | `items`, filter (`query/vehicleType/status/date`), pagination (`page/total/hasMore`), loading flags | ViolationList, Dashboard, Notification (deep-link) |
| `MonitoringProvider` | `lib/providers/monitoring_provider.dart` (100) | `MonitoringService` | `cameras`, `snapshot`, `selectedCameraId`, `error`, **`Timer` polling** | LiveMonitoring |
| `StatisticsProvider` | `lib/providers/statistics_provider.dart` (61) | `StatisticsService` | `data`, `period`, `isLoading`, `error` | Statistics |
| `NotificationProvider` | `lib/providers/notification_provider.dart` (53) | `NotificationService` | `items`, `isLoading`, `error`, `unreadCount` | MainShell (badge), Dashboard, NotificationScreen |

### 3.2 AppProvider (`lib/providers/app_provider.dart`)

**Enum:** `AuthStatus { unknown, authenticated, unauthenticated }` (`app_provider.dart:8`)

| Metode | Baris | Logika |
|---|---|---|
| `bootstrap()` | `:28-39` | No-op bila status sudah bukan `unknown`. Panggil `_authService.restoreSession()`; user null → `unauthenticated`; exception → `unauthenticated`. |
| `login({email, password, rememberMe})` | `:41-70` | `isLoading=true`, clear error → service login → sukses: `authenticated`, return `true`. `ServiceException` → `_error = e.message`. Generic → `'Tidak dapat terhubung ke server. Coba lagi.'` (`:65`). Kegagalan return `false`. |
| `logout()` | `:72-78` | Service logout (hapus prefs) → `_user = null` → `unauthenticated` → **reset `_tabIndex = 0`**. |
| `setTab(int)` | `:80-84` | No-op bila index sama (cegah rebuild percuma). |
| `clearError()` | `:86-90` | Guard: hanya notify bila `_error != null`. |
| `updateProfile({name, email})` | `:92-97` | **In-memory saja** via `user.copyWith` — tidak persist ke prefs. |
| `changePassword({currentPassword, newPassword})` | `:99-110` | **Mock inline di provider** (bukan di service): delay 500 ms (`:103`); current harus == `AppStrings.demoPassword` else `AuthException('Password saat ini tidak sesuai.')` (`:104-106`); new harus beda dari current (`:107-109`). |

**Getter turunan:** `isAuthenticated => status == AuthStatus.authenticated` (`:26`).

### 3.3 DashboardProvider (`lib/providers/dashboard_provider.dart`)

- `load({bool refresh = false})` (`:20-36`):
  - Re-entrancy guard: `if (_isLoading) return` (`:21`) — cegah panggilan ganda.
  - `refresh: false` (panggilan pertama) → reset `_error` jadi null dulu (`:23`); `refresh: true` → error lama dipertahankan selama memuat.
  - Sukses → `_data = result`.
  - `ServiceException` → `_error = e.message`; generic → `'Gagal memuat ringkasan dashboard.'` (`:31`).
- **Tidak ada timer/stream** — refresh manual oleh: pull-to-refresh (`dashboard_screen.dart:50`), setelah verifikasi dari detail (`violation_detail_screen.dart:274`), kembali dari detail (`dashboard_screen.dart:104`).

### 3.4 ViolationProvider (`lib/providers/violation_provider.dart`)

- **Konstanta:** `_pageSize = 6` (`:11`) — 6 item per halaman.
- **State filter:** `_query`, `_vehicleType`, `_status`, `_date` + pagination `_page`, `_total`, `_hasMore`, `_isLoading`, `_isLoadingMore`, `_error`.
- **Getter turunan `hasActiveFilter`** (`:35-39`): true bila query non-kosong ATAU salah satu filter tidak null.

| Metode | Baris | Logika |
|---|---|---|
| `load({showLoading = true})` | `:41-71` | Reset ke page 1, **ganti seluruh list**. Error fallback `'Gagal memuat data pelanggaran.'` (`:66`). |
| `loadMore()` | `:73-99` | Guard `_isLoadingMore \|\| !_hasMore` (`:74`). Request `page: _page+1`, **append** ke list. Error fallback `'Gagal memuat data berikutnya.'` (`:94`). |
| `search(q)` | `:101-105` | No-op bila query tidak berubah → lalu `load()`. |
| `setVehicleType(t)` / `setStatus(s)` / `setDate(d)` | `:107/:112/:117` | Set filter → `load()` |
| `clearFilters()` | `:122-128` | Nol-kan semua filter → `load()` |
| `refresh()` | `:130` | = `load(showLoading: false)` — refresh senyap (tanpa skeleton) |
| `updateStatus(id, status, {note})` | `:132-143` | Await `_service.verify(...)` → tukar item **in-place by index** → notify. **Tidak dibungkus try/catch di sini** — layar detail yang menangkap. |

- **Debounce pencarian 420 ms dimiliki oleh screen**, bukan provider (`violation_list_screen.dart:26,43-49`).
- `items` getter mengembalikan `List.unmodifiable` (`:25`).

### 3.5 MonitoringProvider (`lib/providers/monitoring_provider.dart`) — satu-satunya polling

- **State:** `Timer? _timer`, `bool _disposed`, `_cameras`, `_snapshot`, `_selectedCameraId`, `_isLoading`, `_error`.
- **Getter turunan `selectedCamera`** (`:29-32`): cari by id → `firstOrNull`.

| Metode | Baris | Logika |
|---|---|---|
| `start()` | `:34-38` | Idempoten (`if (_timer != null) return`) → `_loadCameras()` sekali → **`Timer.periodic(Duration(seconds: 3), (_) => refresh())`** (`:37`) |
| `stop()` | `:40-43` | Cancel + null-kan timer |
| `_loadCameras()` | `:45-61` | loading → `fetchCameras()` → default `_selectedCameraId ??= kamera pertama` → `_fetchSnapshot()`. Error: `ServiceException.message` atau `'Gagal memuat status kamera.'` (`:56`) |
| `refresh()` | `:63-66` | No-op bila belum ada kamera terpilih |
| `_fetchSnapshot()` | `:68-80` | Tangkap `cameraId` lokal; error → `'Koneksi monitoring terputus.'` (`:77`); selalu `_safeNotify()` |
| `selectCamera(id)` | `:82-88` | No-op bila sama → **clear `_snapshot`** (skeleton muncul) → notify → fetch |
| `_safeNotify()` | `:90-92` | Skip notify bila `_disposed` (cegah exception pasca-dispose) |
| `dispose()` | `:94-99` | `_disposed = true` + `stop()` |

**Lifecycle tie-in:** `LiveMonitoringScreen` mengikat start/stop ke aktifitas tab:
- `initState`: start bila `widget.active` (`live_monitoring_screen.dart:34-36`)
- `didUpdateWidget`: start saat tab jadi 1, stop saat pindah (`:40-48`)
- `dispose`: selalu stop (`:50-54`)
- Flag `active = (app.tabIndex == 1)` diberikan oleh `main_shell.dart:36`

### 3.6 StatisticsProvider (`lib/providers/statistics_provider.dart`)

- **Enum:** `StatisticsPeriod { daily, weekly, monthly }` (`:7`) + extension `label` → `'Harian' | 'Mingguan' | 'Bulanan'` (`:9-15`).
- **Getter turunan `activeChart`** (`:32-36`): switch period → `_data?.daily/weekly/monthly ?? []`.
- `load({refresh})` (`:38-54`): pola sama dengan Dashboard; fallback `'Gagal memuat statistik.'` (`:49`).
- `setPeriod()` (`:56-60`): **tidak memanggil service** — hanya men-switch deret yang sudah di-fetch sekaligus.

### 3.7 NotificationProvider (`lib/providers/notification_provider.dart`)

- **Getter turunan `unreadCount`** (`:19`): `items.where((i) => !i.isRead).length`.
- `load({refresh})` (`:21-37`): fallback `'Gagal memuat notifikasi.'` (`:32`).
- `markRead(id)` (`:39-46`): await service → `copyWith(isRead: true)` in-place → notify.
- `markAllRead()` (`:48-52`): await service → map semua jadi read.

### 3.8 Interaksi Antar-Provider (cross-provider)

| # | Dari → Ke | Aksi | Lokasi |
|---|---|---|---|
| 1 | ViolationDetail → **DashboardProvider** | `load(refresh: true)` setelah verifikasi/tolak — dashboard ikut ter-update karena berbagi data dengan statistics service | `violation_detail_screen.dart:274` |
| 2 | Notification → **ViolationProvider + AppProvider** | Deep-link: `search(violationId)` lalu `setTab(2)` | `notification_screen.dart:197-201` |
| 3 | Dashboard/Monitoring → **AppProvider** | Navigasi tab: `setTab(2)` (tab "Data") | `dashboard_screen.dart:78`, `live_monitoring_screen.dart:122` |
| 4 | MainShell/Dashboard → **NotificationProvider** | Baca `unreadCount` untuk badge | `main_shell.dart:33`, `dashboard_screen.dart:66` |
| 5 | Login/Splash → **AppProvider** | `login()` / `bootstrap()` → tentukan route | `login_screen.dart:58-67`, `splash_screen.dart:54` |
| 6 | Profile → **AppProvider** | `updateProfile`, `changePassword`, `logout` | `profile_screen.dart:182,253,437` |

**Kunci konsistensi data:** `DashboardProvider` dan `StatisticsProvider` memakai **instans `MockStatisticsService` yang sama** (`app.dart:40,49`), dan service itu membaca list mutable milik `MockViolationService` — sehingga verifikasi pelanggaran otomatis terlihat di dashboard & statistik setelah refresh.

---

## 4. Alur Navigasi & Routing

### 4.1 Tabel Route (`lib/core/routes/app_routes.dart:1-7`)

| Konstanta | Path | Layar | Args |
|---|---|---|---|
| `AppRoutes.splash` | `/splash` | `SplashScreen` | — |
| `AppRoutes.login` | `/login` | `LoginScreen` | — |
| `AppRoutes.main` | `/main` | `MainShell` | — |
| `AppRoutes.violationDetail` | `/violation-detail` | `ViolationDetailScreen` | **wajib** `ViolationModel` |
| `AppRoutes.notifications` | `/notifications` | `NotificationScreen` | — |

### 4.2 Router (`lib/core/routes/app_router.dart`)

- `onGenerateRoute` (`:12-31`): switch per `settings.name`.
  - `/violation-detail` dengan argumen bukan `ViolationModel` → `_MissingArgumentScreen` ("Data pelanggaran tidak tersedia." + tombol pop) (`:60-87`)
  - Path tak dikenal → `_UnknownRouteScreen` ("Halaman tidak ditemukan" + tombol "Kembali ke Login" yang clear stack ke `/login`) (`:89-106`)
- **Transisi seragam `_page()` (`:33-57`)** untuk SEMUA route:
  - `transitionDuration: 260 ms`, `reverseTransitionDuration: 220 ms` (`:36-37`)
  - Curve: `easeOutCubic` (maju) / `easeInCubic` (mundur) (`:40-44`)
  - Visual: **`FadeTransition` + `SlideTransition`** dari `Offset(0.02, 0)` → nol (`:45-54`) — geser halus dari kanan + fade

### 4.3 Guard Auth (imperatif, bukan route-level)

> ⚠️ **Tidak ada redirect global.** `/main` bisa dipanggil langsung tanpa auth; yang menjaga hanya alur Splash/Login/Logout.

1. **Splash** (`splash_screen.dart:51-64`): `bootstrap()` → tunggu **min 1500 ms** → `pushReplacementNamed(authenticated ? /main : /login)`.
2. **Login sukses** (`login_screen.dart:65-67`): `pushReplacementNamed(/main)`.
3. **Logout** (`profile_screen.dart:440-443`): `pushNamedAndRemoveUntil(/login, (route) => false, rootNavigator: true)` — seluruh stack dibersihkan.
4. **Route tak dikenal** (`app_router.dart:98-101`): reset stack ke `/login`.

### 4.4 Navigasi Dalam Shell (tab, bukan route)

`MainShell` (`lib/screens/main_shell.dart:34-48`) menyimpan 5 layar hidup dalam **`IndexedStack(index: app.tabIndex)`**, masing-masing dibungkus `TickerMode(enabled: i == tabIndex)` (`:46`) supaya animasi layar non-aktif berhenti (hemat CPU).

| Index | Layar | Label nav |
|---|---|---|
| 0 | `DashboardScreen` | Home |
| 1 | `LiveMonitoringScreen(active: app.tabIndex == 1)` | Live |
| 2 | `ViolationListScreen` | Data |
| 3 | `StatisticsScreen` | Statistik |
| 4 | `ProfileScreen` | Profil |

- `initState` (`:24-27`): muat notifikasi sekali (post-frame) bila masih kosong → untuk badge.
- **Push route di atas shell:** `/notifications` dan `/violation-detail`.
- **Tidak ada FAB** di seluruh aplikasi.

### 4.5 Peta Navigasi

```
                     ┌─────────────┐
                     │   Splash    │  bootstrap() + tunggu ≥1500ms
                     └──────┬──────┘
              authenticated │ │ unauthenticated
                    ┌───────▼──────┐      ┌───────▼──────┐
                    │  MainShell   │◄────►│    Login     │
                    │  (IndexedStack)     │  /login      │
                    └──────┬──────┘      └───────┬──────┘
      ┌──────┬─────┬──────┼──────┬──────┐       │ Masuk sukses → /main
      ▼      ▼     ▼      ▼      ▼      │       │ (pushReplacement)
   [0]    [1]   [2]    [3]    [4]       │       │
  Home   Live  Data  Statistik Profil   │       │
    │      │     │      │        │      │       │
    │      │     │      │        ├─ Edit Profil (dialog)
    │      │     │      │        ├─ Ubah Password (dialog)
    │      │     │      │        ├─ Tentang (bottom sheet)
    │      │     │      │        ├─ Bantuan (bottom sheet)
    │      │     │      │        └─ Keluar → konfirmasi → /login (clear stack)
    │      │     │      │
    │      │     │      └─ Ganti periode Harian/Mingguan/Bulanan (in-place)
    │      │     │
    │      │     ├─ Detail Pelanggaran ──► /violation-detail (push)
    │      │     │        └─ Verifikasi/Tidak Valid/Catatan → pop + refresh Dashboard
    │      │     └─ Cari (debounce 420ms) + filter chip + tanggal + Muat Lebih Banyak
    │      │
    │      ├─ Pilih kamera (chip) · alert "Lihat" → setTab(2)
    │      │
    ├─ Bell ──► /notifications (push)
    │            └─ Tap notifikasi ber-ViolationId → pop + search(id) + setTab(2)
    ├─ "Statistik"/"Lihat semua" → setTab(2)
    └─ Kartu pelanggaran → /violation-detail (push)
```

---

## 5. Alur Data & Logika Bisnis

### 5.1 Lapisan Service Abstrak

| Interface | File | Metode |
|---|---|---|
| `AuthService` | `lib/services/auth_service.dart:3-13` | `login({email,password,rememberMe}) → UserModel`, `restoreSession() → UserModel?`, `logout()` |
| `ViolationService` | `lib/services/violation_service.dart:19-36` | `fetchViolations({query,vehicleType,status,date,page,limit}) → ViolationsPage`, `fetchById(id)`, `verify({id,status,note})` |
| `MonitoringService` | `lib/services/monitoring_service.dart:4-8` | `fetchCameras()`, `fetchSnapshot(cameraId)` |
| `StatisticsService` | `lib/services/statistics_service.dart:3-7` | `fetchDashboard()`, `fetchStatistics()` |
| `NotificationService` | `lib/services/notification_service.dart:3-9` | `fetchNotifications()`, `markRead(id)`, `markAllRead()` |

**DTO `ViolationsPage`** (`violation_service.dart:3-17`): `items, total, page, limit` + **`hasMore => page * limit < total`** (`:16`).

**Error:** `ServiceException(message, {code})` dengan `toString() => message` (`service_exception.dart:1-13`); `AuthException extends ServiceException` (`:11-13`).

### 5.2 Latensi Mock yang Disimulasikan

| Panggilan | Delay | Lokasi |
|---|---|---|
| Login | `AppConfig.mockDelay` (700 ms) | `mock_auth_service.dart:22` |
| Fetch daftar pelanggaran | `AppConfig.mockDelay` (700 ms) | `mock_violation_service.dart:25` |
| `fetchById` | 250 ms | `mock_violation_service.dart:65` |
| `verify` | 450 ms | `mock_violation_service.dart:79` |
| Dashboard & Statistik | `AppConfig.mockDelay` (700 ms) | `mock_statistics_service.dart:15,50` |
| `fetchCameras` | 200 ms | `mock_monitoring_service.dart:12` |
| `fetchSnapshot` | 180 ms | `mock_monitoring_service.dart:18` |
| Notifikasi fetch / read / all | 300 / 120 / 200 ms | `mock_notification_service.dart:14,20,29` |
| `changePassword` (di provider) | 500 ms | `app_provider.dart:103` |

### 5.3 Auth Mock (`lib/services/mock/mock_auth_service.dart`)

- **Kunci SharedPreferences** (`:11-14`): `session_token`, `session_name`, `session_email`, `session_role`.
- **`login` (`:16-40`):** delay → normalisasi email `trim().toLowerCase()` (`:23`) → bandingkan dengan `AppStrings.demoEmail` + `AppStrings.demoPassword` (case-insensitive email, password exact) → salah → `AuthException('Email atau password salah. Gunakan akun demo yang tersedia.')` (`:26-28`) → benar → return `MockData.user`; **bila `rememberMe`, simpan 4 key ke SharedPreferences** (`:32-38`).
- **`restoreSession` (`:42-54`):** baca `session_token`; kosong → null; selain itu rekonstruksi `UserModel` dari nama/email/role tersimpan (fallback field `MockData.user`).
- **`logout` (`:56-63`):** hapus 4 key.

### 5.4 Violation Mock (`lib/services/mock/mock_violation_service.dart`)

- **Konstruktor (`:8-10`):** `_items = MockData.createViolations()` lalu **sort desc `occurredAt`** (terbaru di atas) — **18 item dibuat segar tiap instance**. Getter `.all` (`:14`) memberi view unmodifiable untuk dibagi ke `MockStatisticsService`.
- **`fetchViolations` (`:16-61`):**
  1. Delay → salin list
  2. **Query** (case-insensitive) dicocokkan ke `id`, `plateNumber`, `location`, `cameraName` (`:28-33`)
  3. Filter **equality** `vehicleType` & `status` (`:34-41`)
  4. Filter **tanggal**: bandingkan hanya year/month/day (`:37-41`)
  5. **Pagination manual**: slice `(page-1)*limit … start+limit` (`:45-54`)
  6. Return `ViolationsPage(total: filtered.length)`
- **`fetchById` (`:63-71`):** first match atau `ServiceException('Data pelanggaran tidak ditemukan.')`
- **`verify` (`:73-87`):** delay 450 ms → cari by id (throw bila hilang) → `copyWith(status:, officerNote: note)` → **mutasi list in-memory** → return item baru.

### 5.5 Generator Data `MockData` (`lib/services/mock/mock_data.dart`, 223 baris)

**User** (`:8-14`): `USR-001`, "Petugas ETLE", `petugas@etle.id`, role "Petugas Verifikasi", token `mock-session-token`.

**Seed:**
- 5 lokasi koridor busway Jakarta (`:16-22`)
- 5 ID kamera `CAM-SUDIRMAN-01`… (`:24-30`)
- 6 nomor plat (`:32-39`)

**`createViolations()` (`:41-98`) — 18 item:**

| Aspek | Rumus | Hasil |
|---|---|---|
| Waktu | `minutesAgo` per index: 12, 46, 95, 180, 320, 500, 780, 1100, 1500, 1900, 2400, lalu `2400 + (i-10)*720` (`:44-57`) | rentang 12 menit → >2 hari lalu |
| Hari ini | `minutesAgo < now.hour*60 + now.minute`; bila lewat tengah malam, clamp ke jam hari ini (`:58-67`) | sebagian besar "hari ini" |
| Jenis | siklus `index % 5`: `{0,2,3}`→motor, `{1,4}`→mobil, else unknown (`:68-72`) | ~11 motor / ~7 mobil |
| Status | siklus `index % 6`: `{0,1,4}`→pending, `{2,3}`→verified, else invalid (`:73-77`) | **9 pending, 6 verified, 3 invalid** |
| ID | `ETLE-2026-0001…0018` (`:79`) | — |
| Plat | `null` bila jenis unknown (`:81`) | — |
| Confidence | `0.72 + (index%7)*0.04` (`:86`) | 0.72–0.96 |
| Bounding box | formula index (`:87-92`) | normalized 0–1 |
| Catatan petugas | hanya bila `index % 6 == 3` (`:93-95`) | 3 item |

**`createCameras()` (`:100-132`) — 4 kamera:** CAM-01 online, CAM-02 online (lastSeen −4 dtk), **CAM-03 offline (lastSeen −18 mnt)**, CAM-04 online (−2 dtk).

**`createNotifications()` (`:134-177`) — 5 notifikasi:**

| ID | Kategori | Waktu | Read? | `violationId` |
|---|---|---|---|---|
| NTF-001 | violation | −12 mnt | ❌ | `ETLE-2026-0001` |
| NTF-002 | system | −40 mnt | ❌ | — |
| NTF-003 | camera | −58 mnt | ❌ | — |
| NTF-004 | violation | −3 jam | ✅ | `ETLE-2026-0002` |
| NTF-005 | system | −1 hari | ✅ | — |

**Deret tren:**
- `dailyTrend()` (`:179-186`): 7 titik berakhir hari ini, nilai tetap `[4,7,5,9,6,8,11]`, label `Sen…Min`
- `weeklyTrend()` (`:188-195`): 4 titik `Minggu 1…4` = 26/34/29/41
- `monthlyTrend()` (`:197-204`): 6 bulan terakhir `[78,92,64,110,96,124]`

### 5.6 Statistics Mock (`lib/services/mock/mock_statistics_service.dart`)

- Konstruktor menerima `MockViolationService` (`:9-11`) → membaca mutasi `verify` secara live.
- **`fetchDashboard` (`:13-46`):**
  - `todayViolations` via `_isSameDay` (`:78-79`)
  - hitung motor/mobil, verified/pending dari `_violationService.all`
  - `weeklyTrend: MockData.dailyTrend()` (`:41`) — **field bernama weeklyTrend diisi data 7-harian**
  - `recentViolations: items.take(4)` (list sudah desc → 4 terbaru)
  - `cameras: MockData.createCameras()`, `serverOnline: true` (selalu)
- **`fetchStatistics` (`:48-76`):** hitung sama + deret `daily/weekly/monthly`; **`totalDetected: items.length + 37`** (`:69`) — offset buatan supaya jumlah deteksi > jumlah pelanggaran.

### 5.7 Monitoring Mock (`lib/services/mock/mock_monitoring_service.dart`)

- `int _tick` (`:8`) bertambah tiap snapshot → data beranimasi.
- `fetchSnapshot` (`:16-95`) membangun **4 `DetectionModel` sintetis** tiap panggilan:
  - ID `DET-$tick-01..04` (`:29,42,55,68`)
  - `shift = (_tick % 4) * 0.04` menggeser posisi box (`:26`); deteksi-3 x = `(_tick % 3) * 0.05 + 0.68` (`:59`); deteksi-4 y bolak-balik `0.34/0.40` (`:73`)
  - Confidence tetap 0.91 / 0.88 / 0.79 / 0.84; `isInBusway` = false/true/true/false → **`hasViolationAlert` selalu true** (`:82`) karena deteksi 2 & 3 di jalur busway
  - `fps: 24 + (_tick % 3)` → 24–26 (`:88`)
  - `violationMessage` diisi hanya saat alert (`:90-92`)

### 5.8 Alur Verifikasi Pelanggaran (state-changing utama)

```
ViolationDetailScreen
  │ tap "Verifikasi" / "Tidak Valid" / "Tambah Catatan"
  ▼
_showNoteDialog (opsional, bila verifikasi/tolak)  ── Batal → batal
  │ Simpan
  ▼
_isSubmitting = true  (tombol jadi spinner + disabled)
  ▼
ViolationProvider.updateStatus(id, status, note)
  │ await MockViolationService.verify → delay 450ms → mutasi list in-memory
  ▼
_local _violation = _violation.copyWith(...)   (UI optimistis)
  ▼
DashboardProvider.load(refresh: true)          (cross-provider refresh)
  │ MockStatisticsService membaca list yang sama → angka dashboard ikut berubah
  ▼
Snack: "Pelanggaran berhasil diverifikasi." / "Data ditandai sebagai tidak valid."
  │ atau catch → "Gagal memperbarui status. Coba lagi."
  ▼
finally: _isSubmitting = false
```

### 5.9 Alur Deep-Link Notifikasi

```
NotificationScreen tile tap
  ▼
bila belum read → NotificationProvider.markRead(id)   ( gagal → snackbar )
  ▼
bila notification.violationId != null:
  1. Navigator.pop()            ← keluar dari /notifications
  2. ViolationProvider.search(violationId)   ← set query = "ETLE-2026-0001"
  3. AppProvider.setTab(2)      ← pindah ke tab Data
  ▼
Layar Data Pelanggaran tampil dengan pencarian terisi → 1 hasil cocok
```

### 5.10 Polling Monitoring (satu-satunya timer di app)

```
User pindah ke tab Live (tabIndex == 1)
  ▼
LiveMonitoringScreen.didUpdateWidget → MonitoringProvider.start()
  ▼
_loadCameras() → fetchCameras (200ms) → pilih kamera pertama → _fetchSnapshot
  ▼
Timer.periodic(3 detik) ──► refresh() ──► _fetchSnapshot (180ms) ──► snapshot baru
  │                                                                  (box bergerak, fps 24-26)
  ▼
User pindah tab / dispose → stop() → Timer dibatalkan
```

---

## 6. UI/UX per Layar

### Konvensi bersama semua layar data

**Triad state seragam** (hampir semua layar):
1. `error != null && data == null` → `AppErrorView` (tinggi tetap 320–460 px) + tombol "Coba Lagi"
2. `data == null` → **skeleton** (`SkeletonBox`/`ListSkeleton` dengan pulse 900 ms)
3. List kosong → `EmptyView` (ikon + judul + pesan + aksi opsional)
4. Ada data → konten

**Pull-to-refresh** selalu `RefreshIndicator(color: AppColors.blue)` + `AlwaysScrollableScrollPhysics`.

**Padding horizontal responsif** (`lib/core/utils/responsive.dart:13-17`): **32 px** bila lebar ≥ 720 (tablet), selain itu **20 px**; top 16, bottom 32. Grid statistik: **4 kolom** bila lebar ≥ 600, else 2 (`:10-11`).

---

### 6.1 Splash Screen

**File:** `lib/screens/splash/splash_screen.dart` (188 baris)

**Layout atas → bawah:**
1. `Scaffold` background `navy` (`:74-75`)
2. `Container` gradasi `LinearGradient` topLeft→bottomRight `[navy, navyDark]` (`:76-83`)
3. `Stack` (`:84-162`):
   - Dua lingkaran dekoratif `_Glow` (260 px biru di kanan-atas `:86-90`; 300 px biru-gelap di kiri-bawah `:91-95`) — radial gradient alpha 0.25→0
   - Konten tengah:
     - `AppLogo(size: 96)` dalam `ScaleTransition` (`:103-106`)
     - 24 px → nama app `fontSize: 26` putih (`:107-114`)
     - 8 px → tagline putih alpha 0.7 (`:115-121`)
     - 44 px → `CircularProgressIndicator` 26×26, stroke 2.4, biru, track putih 0x33 (`:122-131`)
     - 14 px → "Memeriksa koneksi sistem..." putih alpha 0.55 (`:132-138`)
   - Footer bawah: "Prototype Akademik • ETLE Smart Detection" putih alpha 0.35, 10 px (`:144-161`)

**Animasi:** `AnimationController` **900 ms** (`:23-26`); fade `easeOut` (`:28-31`); scale `0.86 → 1` dengan `Curves.easeOutBack` (`:33-36`); di-dispose (`:66-70`).

**Perilaku:**
- Status bar transparan + ikon terang (`:41-47`)
- `_bootstrap()` post-frame (`:51-64`): `AppProvider.bootstrap()` → jamin **splash minimum 1500 ms** (elapsed time dikurangi `:56-59`) → `pushReplacementNamed(/main)` bila autentik, else `/login` (`:61-63`)

---

### 6.2 Login Screen

**File:** `lib/screens/auth/login_screen.dart` (336 baris)

**Layout atas → bawah:**
1. `Scaffold` background `navy` (`:73-74`)
2. `SafeArea → LayoutBuilder → SingleChildScrollView` (`keyboardDismissBehavior: onDrag`) dengan `minHeight` = tinggi layar (`:75-81`)
3. **Header navy** padding `LTRB(24,36,24,28)` (`:84-107`):
   - `AppLogo(size: 54)` (`:90`)
   - "Selamat datang kembali" `headline` putih (`:92-97`)
   - "Masuk untuk memantau indikasi pelanggaran jalur busway." putih 0.65 (`:99-104`)
4. **Lembar putih** `maxWidth: 560`, radius atas **28** (`:108-117`)
5. `Form(_formKey)` (`:118-249`):
   - "Masuk ke akun" `title` + subtitle muted (`:123-128`)
   - **Banner error inline** `InlineErrorBanner` bila `app.error != null`, bisa ditutup (`:129-135`)
   - 20 px → **Email** `AppTextField` (hint `nama@etle.id`, ikon `mail_outline`, keyboard email, action `next`, autofill, validator email, `onChanged` clear error) (`:137-147`)
   - 16 px → **Password** `AppTextField` (hint "Minimal 8 karakter", ikon `lock_outline`, action `done`, suffix toggle mata dengan tooltip "Tampilkan/Sembunyikan password", ikon 20 px) (`:149-174`)
   - 8 px → **Baris "Ingat saya"**: `Checkbox` 24×24 radius 6 (`:178-192`) + label toggle (`:194-202`, default **true** `:28`) + **"Lupa password?"** `TextButton` trailing (`:204-211`)
   - 12 px → **Tombol "Masuk"** `AppButton` ikon `login_rounded`, `isLoading` dari provider, disabled saat loading (`:215-220`)
   - 18 px → **Kartu kredensial demo** (`_DemoCredentialCard`, `:282-336`): bg `blueSoft`, radius 14, border biru 0.15, ikon info, teks "Akun demo" + `petugas@etle.id • etle12345`, aksi **"Isi otomatis"** bergaris bawah (`:319-328`)
   - 22 px → divider "ETLE Smart Detection v1.0" (`:224-238`)
   - Catatan verifikasi `AppStrings.verificationNote` centered (`:240-247`)

**Interaksi:**

| Target | Hasil |
|---|---|
| "Isi otomatis" | isi `petugas@etle.id` / `etle12345`, clear error (`:49-53`) |
| "Masuk" / submit password | unfocus → validate → `AppProvider.login(...)` → sukses `pushReplacementNamed(/main)` (`:55-68`) |
| "Lupa password?" | `AlertDialog` ikon `support_agent_rounded`, judul "Lupa Password", tombol "Mengerti" (`:262-279`) |
| Checkbox / label "Ingat saya" | toggle `_rememberMe` |
| Ikon mata | toggle `obscureText` |
| Perubahan field apa pun | `app.clearError()` |

**State:** loading → tombol jadi spinner + form disabled; error → hanya banner inline (tanpa snackbar); status bar terang transparan.

---

### 6.3 Main Shell + Bottom Navbar

**File:** `lib/screens/main_shell.dart` (56 baris) + `lib/widgets/bottom_navbar.dart` (139 baris)

- Body = `IndexedStack` + `TickerMode` ([§4.4](#44-navigasi-dalam-shell-tab-bukan-route)).
- **Tanpa AppBar, tanpa FAB** — tiap layar menyediakan header `SafeArea` sendiri.

**BottomNavbar:**
- Container `surface`, border atas `outline`, shadow navy 0.06, blur 24, offset `(0,-6)` (`:48-59`); tinggi tetap **64** + `SafeArea(top:false)` (`:60-63`)
- Item (`:18-44`): `grid_view_rounded`/Home, `videocam`/Live, `description`/Data, `bar_chart`/Statistik, `person`/Profil
- Per item: `Semantics(selected, button, label)` + `InkWell` (`:69-74`)
- **Pill indikator aktif**: `AnimatedContainer` **220 ms easeOut**, 40×26, bg `blueSoft` (`:78-88`); ikon 21 px biru bila aktif, `textMuted` bila tidak (`:92-98`)
- **Badge unread**: titik `danger` 7 px di `right:6, top:2` pada index 0 bila `unreadNotifications > 0` (`:99-111`)
- Label `labelSmall` 10.5 px, `w600` aktif / `w500` pasif (`:116-127`)

---

### 6.4 Dashboard Screen

**File:** `lib/screens/dashboard/dashboard_screen.dart` (553 baris)

**Struktur:** `SafeArea → RefreshIndicator → CustomScrollView` + `SliverPadding` (`:47-87`)

1. **Header** (`_Header`, `:110-208`):
   - Salam waktu-waktu: `<11` pagi, `<15` siang, `<19` sore, else malam (`:125-139`)
   - Nama user `headline` 22 px, ellipsis (`:141-146`)
   - Tanggal via `DateFormatter.day()` (`:148-151`)
   - **Lonceng notifikasi**: `CircleBorder` 44×44 (`:158-176`) → push `/notifications`; saat pop → `NotificationProvider.load(refresh: true)`
   - **Badge unread**: pill `danger` min 17×17, border putih 2 px, teks putih 9 px `w700`, tampil **`9+`** bila > 9 (`:177-200`)
   - 10 px → `AppAvatar(initials)` (`:204`)
2. **Percabangan** (`:65-80`):
   - error && tanpa data → `AppErrorView` tinggi 360, retry `dashboard.load` (`:66-72`)
   - tanpa data → `_DashboardSkeleton` (`:521-553`)
   - else → `_DashboardContent`
3. **Isi konten** (`:210-362`):
   - **`_SystemStatusCard`** (`:364-404`): dua `_StatusItem` dipisah divider 1×34
     - Server: ikon `dns_rounded`, "Online"/"Offline", warna success/danger
     - Kamera: `videocam_rounded`, "`online/total` aktif", success bila semua online, else warning
     - `_StatusItem` (`:406-467`): kotak ikon 34×34 radius 10 @ alpha 0.10; label `labelSmall`; titik 6 px + nilai `caption w600`
   - 20 px → SectionHeader **"Ringkasan Hari Ini"** / "Data indikasi pelanggaran jalur busway" (`:233-236`)
   - 12 px → **Grid 4 `StatCard`** via `LayoutBuilder`+`Wrap` (spacing 12), kolom = `Responsive.statColumns` (`:238-280`):

     | Kartu | Ikon | Aksen | Caption |
     |---|---|---|---|
     | Total Pelanggaran | `gavel_rounded` | navy | "`verified` terverifikasi" |
     | Pelanggaran Hari Ini | `today_rounded` | blue | "`pending` menunggu" |
     | Kendaraan Motor | `two_wheeler_rounded` | warning | — |
     | Kendaraan Mobil | `directions_car_rounded` | success | — |

   - 24 px → SectionHeader **"Tren Pelanggaran"** / "Tujuh hari terakhir" + aksi **"Statistik"** (`:282-287`) → `setTab(2)`
   - 10 px → `AppCard` berisi **`ViolationLineChart(points: weeklyTrend)`** (`:289-292`)
   - 24 px → SectionHeader **"Status Kamera"** / "`online` dari `total` kamera aktif" (`:294-297`)
   - `AppCard` berisi daftar **`_CameraRow`** (`:469-519`): ikon kamera 18 px (success/danger), nama `caption w600`, lokasi `labelSmall`, `StatusBadge(compact)` "Aktif"/"Offline", divider indent 16 kecuali terakhir
   - 24 px → SectionHeader **"Aktivitas Terbaru"** / "Indikasi pelanggaran terakhir" + aksi **"Lihat semua"** (`:312-317`) → `setTab(2)`
   - Kosong → `AppCard` + `EmptyView('Belum ada aktivitas')` (`:319-325`); else → `ViolationCard` per item (`:327-332`)
   - 4 px → **kotak disclaimer**: bg `surfaceAlt`, border outline, ikon `verified_user_outlined`, teks `labelSmall height 1.5` (`:334-358`)

**Skeleton** (`:521-553`): `SkeletonBox(68, r14)` → 20 → `160×16` → 14 → 4× `160×140` Wrap(12) → 24 → `140×16` → 12 → `200` → 24 → `ListSkeleton(2)`.

**Interaksi:** kartu stat "Statistik" & "Lihat semua" → `setTab(2)`; kartu pelanggaran → `/violation-detail` (pop → refresh dashboard); pull-to-refresh → `load(refresh: true)`; load di `initState` post-frame (`:34-39`).

---

### 6.5 Live Monitoring Screen

**File:** `lib/screens/monitoring/live_monitoring_screen.dart` (576 baris)

**Lifecycle:** flag `active` (`:19-21`); `initState` start bila active (`:31-37`); `didUpdateWidget` start/stop saat tab berubah (`:40-48`); `dispose` selalu stop (`:51-54`).

**Layout** (`SafeArea → RefreshIndicator → ListView`):
1. **Baris header** (`:68-88`): judul "Live Monitoring" `headline`, subtitle "Pemrosesan OpenCV • MOG2 + Morfologi" `bodyMuted`; trailing **`_ConnectionPill`** (`:131-175`):
   - Radius 999, padding `10/7`, bg warna @0.10
   - loading → warning/"Menghubungkan"; online → success/"Terhubung"; else danger/"Offline"
   - Titik 7 px + teks `labelSmall w600`
2. 18 px → **strip chip kamera** (bila cameras non-empty): `SizedBox(38)` horizontal, gap 8 (`:90-107`)
   - **`_CameraChip`** (`:177-225`): `InkWell` radius 999 → `AnimatedContainer` **180 ms**; terpilih = bg/border `navy` + teks putih `w600`; tidak = `surface`/`outline`/`textSecondary w500`; titik status 6 px (success/danger); label membuang prefiks "Kamera "
3. **Percabangan** (`:109-123`):
   - error && snapshot null → `AppErrorView` tinggi 340, retry `provider.refresh` (`:110-116`)
   - snapshot null → `_PreviewSkeleton` (`:548-576`: `SkeletonBox` rasio 16/9 radius 16 + 4×78 r12 + 70 r14)
   - else → `_MonitoringContent`
4. **Konten** (`:227-383`):
   - **`DetectionPreview`** (`:251-274`): box dari detections dengan label `"${vehicleType.label} ${confidence*100}%"`, warna **`danger` bila `isInBusway` else `success`** (`:235-246`); box disembunyikan bila offline (`:252`)
     - `badge:` **`_LiveBadge`** (`:385-425`): radius 6, padding `8/4`, bg danger (live) / textSecondary (offline) @0.9, titik putih 6 px, teks "LIVE"/"OFFLINE" 9 px `w700` letterSpacing 0.8
     - `footer:` nama kamera putih `w600` + "`fps` FPS • `waktu`" putih 0.8 (`:254-273`)
   - Bila offline → **`_OfflineBanner`** (`:474-506`): bg `dangerSoft`, border danger 0.3, ikon `videocam_off`, caption "…sedang offline. Tidak ada data yang diterima."
   - Bila `hasViolationAlert` → **`_ViolationAlert`** (`:427-472`): bg `dangerSoft`, ikon `warning_amber`, pesan caption danger `w600`, **tombol "Lihat"** → `setTab(2)` (`:466`)
   - 16 px → **baris 4 metrik mini** gap 8 (`:288-327`):

     | Tile | Ikon | Warna |
     |---|---|---|
     | Terdeteksi | `center_focus_strong_rounded` | blue |
     | Motor | `two_wheeler_rounded` | warning |
     | Mobil | `directions_car_rounded` | success |
     | Busway | `warning_amber_rounded` | danger |

     `_MiniMetric` (`:508-546`): bg `surface`, radius md, border outline, padding `8/10`, ikon 17, nilai 16 px, label 9.5 px ellipsis
   - 16 px → **kartu info** (`:329-369`): lingkaran `blueSoft` 34 px ikon `memory_rounded`, judul "Mode demo computer vision", isi penjelasan bounding box mock / "Tahap 6"
   - 10 px → paragraf disclaimer ROI `labelSmall height 1.5` (`:371-378`)

**Interaksi:** tap chip → `selectCamera(id)`; "Lihat" → `setTab(2)`; pull-to-refresh → `refresh()`; polling hidup/mati mengikuti tab.

---

### 6.6 Violation List Screen ("Data Pelanggaran")

**File:** `lib/screens/violations/violation_list_screen.dart` (345 baris)

**Layout** (`SafeArea → RefreshIndicator → ListView`):
1. **Baris header** (`:62-88`): "Data Pelanggaran" `headline`; "`total` indikasi tercatat" `bodyMuted`; bila `hasActiveFilter` → **`TextButton.icon` "Reset"** ikon `filter_alt_off_rounded` 16 (`:78-86`) — bersihkan search + filter
2. 16 px → **Search field** (`:90-109`): hint "Cari ID, plat, lokasi, atau kamera", prefix `search_rounded` 20, suffix clear `IconButton` (hanya bila teks non-kosong, tooltip "Hapus pencarian"); `onChanged` → setState + **debounce 420 ms** → `ViolationProvider.search(value)` (`:43-49`)
3. 12 px → **baris chip filter** `SizedBox(36)` horizontal (`:111-204`):
   - **6 `_FilterChoice`** (`ChoiceChip`, `showCheckmark: false`, radius 999, padding `h4`, margin-right 8) (`:309-345`):
     `Semua` (clear semua) · `Motor` · `Mobil` · `Menunggu` · `Terverifikasi` · `Tidak Valid`
     - Tidak terpilih: bg `surface`, border `outline`, teks `textSecondary w500`
     - Terpilih: bg `blueSoft`, border `blue@0.4`, teks `blue w600`
     - Tap ulang = toggle-off (`:125-169`)
   - **`ActionChip` tanggal** (`:170-201`): avatar `calendar_today_rounded` 14; label "Tanggal" atau tanggal terformat; status warna sama seperti chip
4. **Percabangan** (`:206-239`):
   - error && kosong → `AppErrorView` tinggi 320 (`:207-213`)
   - loading && kosong → `ListSkeleton(count: 4)` (`:214-215`)
   - kosong → `EmptyView` tinggi 340 (ikon `search_off_rounded`, "Data tidak ditemukan", aksi **"Reset Filter"** bila ada filter aktif) (`:217-232`)
   - else → daftar `ViolationCard` → tap ke detail (`:234-239`)
5. **Footer pagination** (`:240-269`):
   - `hasMore` → `AppButton` secondary full-width **"Muat Lebih Banyak"** ikon `expand_more`, height 46, spinner saat `isLoadingMore` (`:246-253`)
   - else → "Semua data telah ditampilkan" `labelSmall` muted centered (`:258-268`)

**Interaksi lain:**

| Target | Hasil |
|---|---|
| Clear search | kosongkan + `search('')` (`:102-106`) |
| Date chip | `showDatePicker` (`firstDate: now-2y`, `lastDate: now`, help "Filter tanggal kejadian", "Batal"/"Pilih") (`:276-296`); pilih tanggal sama = clear |
| Tap kartu | `/violation-detail`; saat pop → `load(showLoading: false)` (`:298-306`) |
| Pull-to-refresh | `provider.refresh()` |
| Aksi empty-state | clear search + `clearFilters()` |
| Load awal | `initState` (`:31-33`) |

---

### 6.7 Violation Detail Screen

**File:** `lib/screens/violations/violation_detail_screen.dart` (535 baris)

**Layout:**
1. **AppBar** judul "Detail Pelanggaran", leading back → pop (`:34-40`); tema: bg `background`, elevasi 0, judul `AppTypography.title`
2. **ListView** (`:41-43`):
   - **Kartu bukti** `AppCard(padding: 10)` (`:44-114`):
     - `DetectionPreview` dengan 1 `PreviewBox`: label `"${type} ${conf}%"`, warna `warning` (atau `textSecondary` bila status invalid), `isViolation: true`, `showOverlay: _showDetection` (`:48-61`)
     - Badge gambar: **"HASIL DETEKSI" (biru)** / **"FOTO ASLI" (navy)** (`:62-65`)
     - Footer: nama kamera + waktu kejadian putih (`:66-84`)
     - **Toggle segmented** container `surfaceAlt` radius 10 padding 4, dua `_ToggleTab` "Foto Asli" / "Hasil Deteksi" (`:87-111`)
       - `_ToggleTab` (`:458-501`): `InkWell` radius 8 → `AnimatedContainer` **180 ms**; aktif = `surface` + shadow navy 0.06 blur 8 offset (0,2) + teks navy `w600`; non-aktif transparan `textSecondary w500`
   - 16 px → **baris ID** (`:116-133`): `violation.id` `title` + `DateFormatter.dateTime` muted; trailing **`StatusBadge.violation(status)`** ukuran penuh
   - 16 px → **kartu Info** dengan 6 `_InfoRow` dipisah `Divider(height: 20)` (`:135-175`):

     | Baris | Ikon | Nilai |
     |---|---|---|
     | Jenis Kendaraan | `two_wheeler_rounded` | `vehicleType.label` |
     | Nomor Polisi | `pin_outlined` | plat / "Tidak tersedia" |
     | Lokasi | `place_outlined` | lokasi |
     | Kamera | `videocam_outlined` | `cameraName` |
     | Tingkat Keyakinan | `speed_rounded` | `conf*100%` |
     | Waktu Kejadian | `schedule_rounded` | dateTime |

     `_InfoRow` (`:503-535`): ikon 17 muted, label lebar tetap **120** `caption`, nilai rata-kanan `caption w600`
   - **Kartu "Catatan Petugas"** (kondisional, `:177-206`): bg `blueSoft`, border blue 0.18, ikon `sticky_note_2`, judul biru
   - **Kotak disclaimer hukum** (`:207-232`): bg `surfaceAlt`, radius md, ikon `gavel_rounded`, `labelSmall height 1.5`
3. **`bottomNavigationBar: _ActionBar`** (`:365-429`):
   - Container `surface` + border atas outline, padding `16/12`, `SafeArea(top:false)`
   - Row: **"Tidak Valid"** secondary ikon `close_rounded` height 46 + **"Verifikasi"/"Verifikasi Ulang"** primary ikon `verified_rounded` height 46 dengan spinner (`:393-416`); keduanya disabled selama `_isSubmitting`
   - Di bawahnya: `TextButton.icon` **"Tambah Catatan"** ikon `edit_note_rounded` 18 (`:419-423`)

**Dialog** `_showNoteDialog` (`:316-356`): `AlertDialog` judul `AppTypography.title`, deskripsi `bodyMuted`, `TextField` multiline `maxLines:4, minLines:2` hint "Catatan petugas (opsional)", aksi "Batal" + `FilledButton`. Label bervariasi (`:247-257`): verifikasi → "Verifikasi Pelanggaran"/"Verifikasi"; tolak → "Tandai Tidak Valid"/"Tandai Tidak Valid"; catatan → "Tambah Catatan"/"Simpan Catatan".

**Umpan balik** (`_verify` `:246-285`, `_addNote` `:287-314`): dialog → `_isSubmitting=true` → `updateStatus` → update lokal copyWith → **`DashboardProvider.load(refresh: true)`** → snackbar sukses/gagal (`_showSnackBar` `:358-362`: hide + floating navy).

---

### 6.8 Notifications Screen

**File:** `lib/screens/notifications/notification_screen.dart` (365 baris) — push route, bukan tab.

**Layout:**
1. **AppBar** (`:36-50`): judul "Notifikasi", back arrow, trailing **"Tandai semua"** `TextButton` hanya bila `unreadCount > 0`
2. Body = `RefreshIndicator` (`:51-55`)

**Percabangan `_buildBody` (`:59-149`):**

| Kondisi | UI | Baris |
|---|---|---|
| error && items kosong | `AppErrorView` tinggi 420, retry `load(refresh:true)` | `:60-74` |
| loading && kosong | `ListSkeleton(count: 4)` | `:75-81` |
| kosong | `EmptyView` tinggi 460, ikon `notifications_off_rounded`, "Tidak ada notifikasi" | `:82-97` |
| ada data | konten | `:99-148` |

**Konten:**
- Baris ringkasan (bila unread > 0): titik biru 8 px + "`unread` notifikasi belum dibaca" `labelSmall` biru `w600` (`:104-127`)
- **List dikelompokkan** `_groupNotifications` (`:151-172`): "Hari ini" / "Kemarin" / tanggal `DateFormatter.date()`; header grup `label` muted letterSpacing 0.3 (`:129-138`)
- **`_NotificationTile`** (`:211-353`):
  - Padding bawah 10; `Material` bg **`surface` (read) / `blueSoft` (unread)** radius `lgAll` + `InkWell` (`:220-227`)
  - Container padding 14, border `outline` (read) / `blue@0.25` (unread) (`:228-237`)
  - Lingkaran ikon kategori 38×38 (ikon 18) + gap 12 (`:241-250`)
  - Judul `caption` (`w700` unread / `w600` read) + waktu relatif `labelSmall` 10 px (biru bila unread, muted bila read) (`:255-279`)
  - Pesan `labelSmall height 1.5 textSecondary` (`:282-288`)
  - Pill kategori (radius 999, padding `7/2`, 9 px, `w600`) + titik biru unread 7 px (`:290-321`)

**Gaya per kategori** (`:334-365`):

| Kategori | Ikon | fg | bg | Label |
|---|---|---|---|---|
| violation | `gavel_rounded` | danger | dangerSoft | Pelanggaran |
| camera | `videocam_off_rounded` | warning | warningSoft | Kamera |
| system | `settings_suggest_rounded` | blue | blueSoft | Sistem |

**Interaksi:** back → pop; "Tandai semua" → `markAllRead()` + snackbar (`:174-181`); tap tile → markRead (gagal → snackbar) → bila `violationId != null`: **pop + `search(violationId)` + `setTab(2)`** (`:183-202`); pull-to-refresh; load saat masuk bila kosong (`:26-29`).

---

### 6.9 Statistics Screen

**File:** `lib/screens/statistics/statistics_screen.dart` (494 baris)

**Layout** (`SafeArea → RefreshIndicator → ListView`):
1. Judul "Statistik" `headline` + subtitle "Analisis tren pelanggaran dan komposisi kendaraan" (`:44-49`)
2. **Percabangan** (`:51-62`): error && tanpa data → `AppErrorView` tinggi 380; tanpa data → `_StatisticsSkeleton` (`:469-494`: 3× `SkeletonBox(104, r14)`, `320×r16`, `210×r16`); else `_StatisticsBody`
3. **`_StatisticsBody` (`:70-254`):**
   - Precompute `periodTotal` (jumlah chart aktif) dan `peak` (titik maks) (`:78-82`)
   - **3 tile ringkasan** gap 10 (`:87-119`) → `_SummaryTile` (`:256-305`): bg `surface`, radius lg, border outline, padding 12, lingkaran ikon 30 px, nilai 22 px warna aksen, label 10 px ellipsis:

     | Tile | Ikon | Warna |
     |---|---|---|
     | Total Indikasi | `center_focus_strong_rounded` | blue / blueSoft |
     | Terverifikasi | `verified_rounded` | success / successSoft |
     | Menunggu | `schedule_rounded` | warning / warningSoft |

   - 18 px → **Kartu Tren** (`:121-166`):
     - Row: `SectionHeader('Tren Pelanggaran', 'Indikasi terdeteksi per periode')` + pill **`_PeriodTotal`** "`value` indikasi" (`blueSoft`, radius 999) (`:126-135`)
     - **`_PeriodSelector`** (`:307-360`): container `surfaceAlt` radius 10 border outline padding 4; tiap `StatisticsPeriod` jadi `Expanded` + `AnimatedContainer` **180 ms**; aktif = `surface` + shadow navy 0.06 + navy `w600`; label **Harian / Mingguan / Bulanan**
     - **`ViolationLineChart(height: 190)`** (`:143`)
     - Baris insight puncak: ikon `insights_rounded` 15 + "Puncak pada `label` dengan `value` indikasi." (`:144-163`)
   - 16 px → **Kartu Komposisi Kendaraan** (`:168-208`):
     - `SectionHeader('Komposisi Kendaraan', 'Perbandingan motor dan mobil')`
     - Row: **`VehicleDonutChart(size: 150)`** + gap 16 + dua **`_Legend`** (`:386-433`): Motor = `blue`, Mobil = `navy`; tiap legend: titik 9 px + `caption w600` + kanan "`percent%`"; bawah "`value` kendaraan" muted
   - 16 px → **Kartu Breakdown** (`:210-240`), 4 `_BreakdownRow` (`:435-467`: titik warna 8 px, label `caption`, nilai `caption w700`) dipisah `Divider(height: 20)`:

     | Baris | Warna | Nilai |
     |---|---|---|
     | Total pelanggaran | danger | `totalViolations` |
     | Terverifikasi | success | `verified` |
     | Menunggu verifikasi | warning | `pending` |
     | Rasio verifikasi | blue | `verified/total*100%` (guard 0%) (`:233-235`) |

   - 10 px → footnote "Data mock • diperbarui otomatis saat backend terhubung" centered (`:242-249`)

**Interaksi:** segmen periode → `setPeriod()` (tanpa fetch); pull-to-refresh; load di `initState` (`:25-30`); chart **non-interaktif** (`LineTouchData/PieTouchData enabled: false`).

---

### 6.10 Profile Screen

**File:** `lib/screens/profile/profile_screen.dart` (704 baris, `StatelessWidget`)

**Layout** (`SafeArea → ListView`):
1. Judul "Profil" + subtitle "Kelola akun dan preferensi aplikasi" (`:31-36`)
2. `user == null` → kartu "Data pengguna tidak tersedia." (`:38-44`)
3. Selain itu:
   - **`_ProfileHeader`** (`:453-560`): container padding 18, gradasi `navy → navyDark`, radius lg, shadow navy 0.18 blur 20 offset (0,8) (`:460-476`)
     - Row: `AppAvatar(size: 58, bg white@0.14)` + gap 14; nama `title` 19 px putih ellipsis; email `caption` putih 0.72; **pill role** (putih@0.12, radius 999, padding `9/3`, 10 px `w600`) (`:479-531`)
     - Gap 16 → divider putih@0.1 → gap 12 → baris "ID Petugas": ikon `badge_outlined` 14 + label putih 0.65 + `user.id` putih `w600` (`:533-555`)
   - 22 px → SectionHeader **"Akun"** / "Informasi dan keamanan akun" (`:48-52`)
   - `AppCard(padding: zero)` berisi 2 `_MenuTile` + divider indent 56 (`:53-72`):
     - "Edit Profil" / "Perbarui nama dan email" (`person_outline_rounded`) → dialog edit
     - "Ubah Password" / "Ganti kata sandi akun" (`lock_outline_rounded`) → dialog ganti password
   - 22 px → SectionHeader **"Aplikasi"** / "Informasi dan dukungan" (`:74-78`)
   - `AppCard` + divider (`:79-98`):
     - "Tentang Aplikasi" (`info_outline_rounded`) → bottom sheet
     - "Pusat Bantuan" (`help_outline_rounded`) → bottom sheet
   - 22 px → **kartu logout** `AppCard(bg: dangerSoft, border: danger@0.2)` berisi `_MenuTile(color: danger)` **"Keluar"** / "Akhiri sesi petugas saat ini" (`logout_rounded`) (`:100-111`)
   - 20 px → footer centered: `AppLogo(size: 40)`, "ETLE Smart Detection • v1.0.0", "Mode demo • data mock" (`:113-135`)

**`_MenuTile`** (`:562-626`): `InkWell` radius lg padding `h16/v13`; kotak ikon 34×34 radius 10 tint `color@0.09` (ikon 17); judul `caption w600` (danger bila warna danger); subtitle `labelSmall`; trailing `chevron_right_rounded` 20.

**Dialog & sheet:**

1. **Edit Profil** (`:142-194`): `AlertDialog` + `Form` 2 `AppTextField` — "Nama Lengkap" (`Validators.required`) & "Email" (`Validators.email`); aksi "Batal" / "Simpan" → `updateProfile` → pop → snackbar **"Profil berhasil diperbarui."**
2. **Ubah Password** (`:196-286`): `StatefulBuilder` + 3 field — "Password Saat Ini" (obscure, required), "Password Baru" (`Validators.newPassword`), "Konfirmasi Password" (`Validators.confirmPassword`); `FilledButton` disabled saat loading + spinner 16×16 putih (`:271-280`); sukses → "Password berhasil diubah."; `AuthException` → snackbar `e.message`; lain → "Gagal mengubah password. Coba lagi." (`:259-269`)
3. **Tentang** (`:288-333`): `showModalBottomSheet(showDragHandle: true)` — `AppLogo(64)`, nama, tagline, deskripsi, `Wrap` 3 pill fitur ("Deteksi Real-time", "Verifikasi Petugas", "Statistik"), "Versi 1.0.0 • Build demo"
4. **Pusat Bantuan** (`:335-412`): sheet `isScrollControlled`, 4 `_HelpItem` (Dashboard, Live Monitoring, Data Pelanggaran, Statistik — lingkaran `blueSoft` 32 px) + catatan warning "Versi demo menggunakan data mock…"
5. **Konfirmasi Logout** (`:414-444`): `AlertDialog` → "Batal" (false) / **"Keluar" bg `danger`** (true) → `logout()` → `pushNamedAndRemoveUntil(/login)` (`:440-443`)

---

## 7. Design System

### 7.1 Warna (`lib/core/constants/app_colors.dart:3-24`)

| Token | Hex | Token | Hex |
|---|---|---|---|
| `navy` | `#102C50` | `success` | `#239B69` |
| `navyDark` | `#0A1F3A` | `successSoft` | `#E7F6EF` |
| `blue` (primer) | `#2675D8` | `warning` | `#E8A33A` |
| `blueDark` | `#1D5FB3` | `warningSoft` | `#FDF3E3` |
| `blueSoft` | `#EAF2FD` | `danger` | `#DC4C4C` |
| `background` | `#F5F7FA` | `dangerSoft` | `#FBEAEA` |
| `surface` | `#FFFFFF` | `outline` | `#E3E8EF` |
| `surfaceAlt` | `#F8FAFC` | `outlineStrong` | `#CBD5E1` |
| `textPrimary` | `#0F172A` | `textSecondary` | `#64748B` |
| `textMuted` | `#94A3B8` | `overlay` | `#99102C50` (navy 60%) |

### 7.2 Tipografi — Inter (`lib/core/theme/app_typography.dart`)

| Style | Ukuran | Line-height | Weight | Tracking | Baris |
|---|---|---|---|---|---|
| `display` | 30 | 1.15 | 700 | −0.6 | `:8-15` |
| `headline` | 24 | 1.2 | 700 | −0.4 | `:17-24` |
| `title` | 18 | 1.3 | 600 | −0.2 | `:26-33` |
| `subtitle` | 15 | 1.4 | 600 | 0 | `:35-41` |
| `body` | 14 | 1.5 | 400 | 0 | `:43-49` |
| `bodyMuted` | 13 | 1.5 | 400 (textSecondary) | 0 | `:51-57` |
| `caption` | 12 | 1.4 | 500 | 0 | `:59-65` |
| `label` | 12 | 1.3 | 600 | +0.1 | `:67-74` |
| `labelLarge` | 14 | 1.3 | 600 | 0 | `:76-82` |
| `labelSmall` | 11 | 1.3 | 500 | 0 | `:84-90` |
| `metric` | 26 | 1.1 | 700 | −0.5 | `:92-99` |

Pemetaan `textTheme` (`:101-133`): `displaySmall`, `headlineMedium`, `headlineSmall` (20/700/−0.3), `titleLarge`, `titleMedium`, `titleSmall` (14/600), `bodyLarge` (16/400), `bodyMedium`, `bodySmall`, `labelLarge`, `labelMedium` (=label), `labelSmall`.

### 7.3 Radius & Spacing

- **`AppRadius`** (`app_radius.dart:3-15`): `sm=8`, `md=12`, `lg=16`, `xl=20`, `pill=999` + preset `smAll/mdAll/lgAll/xlAll/pillAll`
- **`AppSpacing`** (`app_spacing.dart:2-9`): `xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=20`, `xxl=24`, `xxxl=32`, `huge=40`

### 7.4 Theme Material 3 (`lib/core/theme/app_theme.light` di `app_theme.dart:9`)

| Komponen | Konfigurasi | Baris |
|---|---|---|
| ColorScheme | primary `blue`, secondary `navy`, error `danger`, outline `outline`, surfaceContainerHighest `surfaceAlt` | `:10-29` |
| Base | `useMaterial3: true`, scaffold bg `background`, font Inter, `InkSparkle` | `:31-38` |
| AppBar | bg `background`, elevasi 0, `centerTitle: false`, fg navy, judul `AppTypography.title`, status bar transparan ikon gelap | `:39-51` |
| InputDecoration | filled `surfaceAlt`, padding 16/15, radius `mdAll`, fokus border biru **1.6**, error border `danger` | `:52-86` |
| ElevatedButton | biru/putih, tinggi min **52**, radius md, teks 15/600 | `:87-100` |
| OutlinedButton | fg navy, tinggi 52, sisi `outlineStrong` | `:101-110` |
| TextButton | fg biru, teks 14/600 | `:111-116` |
| Chip | radius pill, sisi outline, teks caption; terpilih = `blueSoft` + biru 600 | `:117-131` |
| Divider | `outline`, 1 px | `:132-136` |
| SnackBar | **floating**, bg navy, teks putih body, radius md, inset 16 | `:137-143` |
| BottomSheet | bg surface, drag handle, radius atas **24** | `:144-151` |
| ProgressIndicator | biru, track `blueSoft` | `:152-156` |
| NavigationBar | bg surface, indikator `blueSoft`, label caption → biru/w600 bila terpilih | `:157-170` |

### 7.5 Responsif (`lib/core/utils/responsive.dart`)

| Konstanta/Fungsi | Nilai | Baris |
|---|---|---|
| `maxContentWidth` | 840 | `:4` |
| `maxFormWidth` | 440 | `:5` |
| `isTablet` | lebar ≥ **720** | `:7-8` |
| `statColumns` | lebar ≥ **600** → 4 kolom, else 2 | `:10-11` |
| `pagePadding` | horizontal **32** (≥720) / **20**; vertikal `LTRB(h, 16, h, 32)` | `:13-17` |
| `centered(child, {maxWidth})` | `Align.topCenter` + `ConstrainedBox` | `:19-27` |

### 7.6 Format Tanggal Indonesia (`lib/core/utils/date_formatter.dart`)

| Method | Format | Contoh | Baris |
|---|---|---|---|
| `dateTime` | `dd MMM yyyy, HH:mm` | 11 Nov 2026, 14:30 | `:29-31` |
| `date` | `dd MMM yyyy` | 11 Nov 2026 | `:33-34` |
| `time` | `HH:mm` | 14:30 | `:36-37` |
| `day` | `dddd, dd MMM` | Selasa, 11 Nov | `:39-41` |
| `shortDay` | `dd/MM` | 11/11 | `:43-44` |
| `month` | `MMM yyyy` | Nov 2026 | `:46-47` |
| `relative` | "Baru saja" / "X menit lalu" / "X jam lalu" / "X hari lalu" / `date()` | 12 menit lalu | `:49-56` |

Bulan: Jan…Des (dengan **Mei, Agu, Okt**); hari: Senin…Minggu (`:2-25`).

---

## 8. Katalog Widget

Semua di `lib/widgets/` kecuali disebut lain.

| # | Widget | File (baris) | Props utama | Fungsi |
|---|---|---|---|---|
| 1 | `AppButton` | `app_button.dart` (81) | `label`, `onPressed?`, `variant` (primary/secondary/ghost/**danger**), `icon?`, `isLoading`, `expanded=true`, `height=52` | Tombol standar; loading → spinner 20 px putih (`:30-39`); `onPressed==null` ⇒ disabled (`:30`) |
| 2 | `AppTextField` | `app_text_field.dart` (67) | `label`, `controller`, `hint`, `prefixIcon`, `suffixIcon`, `obscureText`, `validator`, `onChanged`, `autofillHints`, `maxLines` | Label `label` + gap 8 + `TextFormField`; styling dari theme |
| 3 | `AppCard` | `app_card.dart` (52) | `child`, `padding=16`, `onTap?`, `color=surface`, `borderColor=outline`, `radius=lg` | Dekorasi: radius + border 1 px + shadow navy 0.035 blur 18 offset (0,6) (`:26-37`) |
| 4 | `AppLogo` | `app_logo.dart` (135) | `size=72`, `showText=false`, `light=false` | CustomPaint perisai + garis jalur + lensa biru (`_LogoPainter` `:72-135`); gradasi `blue→navy` |
| 5 | `AppAvatar` | `app_avatar.dart` (44) | `initials`, `size=44`, `backgroundColor=navy` | Lingkaran + inisial `fontSize: size*0.34` `w700`, border putih 1.5 px |
| 6 | `BottomNavbar` | `bottom_navbar.dart` (139) | `selectedIndex`, `onTap`, `unreadNotifications=0` | Nav bawah 64 px, pill animasi 220 ms, badge titik danger ([§6.3](#63-main-shell--bottom-navbar)) |
| 7 | `SectionHeader` | `section_header.dart` (50) | `title`, `subtitle?`, `actionLabel?`, `onAction?` | Judul `title` + subtitle muted + `TextButton` aksi opsional; dipakai 8× di Dashboard/Statistics/Profile |
| 8 | `StatCard` | `stat_card.dart` (73) | `label`, `value`, `icon`, `accent`, `caption?`, `onTap?` | Kartu KPI: kotak ikon 34 radius 10 @0.12, nilai `metric` 26 px, caption warna aksen; hanya di Dashboard |
| 9 | `StatusBadge` | `status_badge.dart` (105) | ctor default (`label,color,icon,compact`); `StatusBadge.violation(status)`; `StatusBadge.notification(category)` | Pill radius 999; mapping warna: pending→warning, verified→success, invalid→danger; compact = font 10 |
| 10 | `state_views` | `state_views.dart` (292) | lihat tabel bawah | Kit state UI |
| 11 | `ViolationCard` | `violation_card.dart` (203) | `violation`, `onTap?` | Kartu daftar: thumbnail 64×68 gradasi navy→blue + ikon kendaraan + bar kuning; ID + badge compact + jenis/plat + waktu + lokasi |
| 12 | `DetectionPreview` | `detection_preview.dart` (240) | `boxes`, `showOverlay`, `aspectRatio=16/9`, `badge?`, `footer?` | Frame CCTV sintetis + bounding box ([§8.1](#81-detectionpreview)) |
| 13 | `ViolationLineChart` | `charts/violation_line_chart.dart` (132) | `points`, `height=180`, `color=blue` | Line melengkung fl_chart, grid horizontal putus-putus, touch mati ([§8.2](#82-chart)) |
| 14 | `VehicleDonutChart` | `charts/vehicle_donut_chart.dart` (71) | `motorcycle`, `car`, `size=180` | Donat mulai −90°, centerSpace 0.29, motor biru / mobil navy, total di tengah |

### 8.0 `state_views.dart` — Kit State UI

| Widget | Props | Visual | Baris |
|---|---|---|---|
| `LoadingView` | `message="Memuat data..."` | spinner 30 px + teks muted, padding 32 | `:8-33` |
| `AppErrorView` | `message`, `title="Terjadi kesalahan"`, `onRetry?` | lingkaran 64 px `dangerSoft` + ikon `cloud_off` 30 danger; **tombol "Coba Lagi" 160 px** secondary height 44 | `:35-98` |
| `EmptyView` | `title`, `message`, `icon=inbox_rounded`, `actionLabel?` | lingkaran 64 px `blueSoft` + ikon biru 30; **tombol aksi 180 px** primary height 44 | `:100-161` |
| `SkeletonBox` | `height=14`, `width=∞`, `radius=8` | pulse **900 ms reverse** opacity 0.45→0.9, fill `outline` | `:163-206` |
| `ListSkeleton` | `count=4` | kartu padding 14: kotak 62×62 + kolom 160×13 / 110×11 / 200×11 | `:208-248` |
| `InlineErrorBanner` | `message`, `onDismiss?` | bg `dangerSoft`, border danger 0.3, ikon `error_outline` 18 + ikon tutup | `:250-292` |

### 8.1 DetectionPreview (`detection_preview.dart`)

- `PreviewBox` (`:8-20`): `box` (BoundingBox normalized), `label`, `color`, `isViolation=false`
- Struktur (`:39-104`): `ClipRRect(radius lg)` → `AspectRatio` → `Stack`:
  - `CustomPaint(_CctvPainter)` — hanya menggambar box bila `showOverlay` (`:47-49`)
  - Scrim gradasi vertikal `0x33000000 → 0x00000000 → 0x88000000`, stops `[0, 0.45, 1]` (`:50-63`)
  - `badge` di `top:10, left:10` (`:64`)
  - Chip **"CCTV"** bawaan di `top:10, right:10`: hitam 0.45, radius 6, titik danger 6 px, teks putih 9 px letterSpacing 1 (`:65-97`)
  - `footer` di `left/right 10, bottom 10` (`:98-99`)
- **`_CctvPainter` (`:107-240`) menggambar:**
  - Background gradasi `#1B2C40 → #0D1B2A` (`:114-120`)
  - Jalan trapesium `#2D3B4A`, horizon di 30% tinggi (`:122-129`)
  - **Jalur busway**: poligon isi `warning@0.18` + garis tepi `warning@0.6` 1.5 px (`:131-155`)
  - 3 garis pemisah lajur putih@0.28, 2 px round cap (`:157-170`)
  - Garis berhenti putih@0.35, 3 px di 62% tinggi (`:172-179`)
  - Per box: isi `color@0.14`, stroke 2.4 px (violation) / 1.8 px (`:188-196`); label chip di atas box (font `(width*0.026).clamp(9,13)` w600, bg `color@0.92` radius 4), suffix **" • BUSWAY"** bila `isViolation` (`:198-226`)
  - Overlay scanline: 1 px putih@0.03 tiap 3 px (`:229-234`)

### 8.2 Chart

**`ViolationLineChart`** (`violation_line_chart.dart:1-132`):
- Kosong → tinggi tetap + "Belum ada data grafik" (`:22-29`)
- Skala: `maxY = ceil(max*1.25)`, `interval = ceil(maxY/4)` min 1 (`:30-34`)
- Konfigurasi fl_chart (`:38-128`): touch **mati**; grid horizontal saja `outline` 1 px dash `[4,4]`; judul kiri reserve 30 (nilai 0 disembunyikan), bawah reserve 26 `interval 1` tampilkan label titik; tanpa border
- Garis: `isCurved: true`, `curveSmoothness 0.3`, lebar **3**, round cap, dot tersembunyi; gradasi bawah `color@0.24 → color@0.02` (`:103-127`)

**`VehicleDonutChart`** (`vehicle_donut_chart.dart:1-71`):
- `Stack(center)`: `PieChart` `sectionsSpace 3`, `centerSpaceRadius: size*0.29`, `startDegreeOffset: -90`, touch mati; motor `blue`, mobil `navy`, radius `size*0.12`, judul tersembunyi; section abu `outline` bila total 0 (`:25-56`)
- Overlay tengah: total `headline` 24 px + "Kendaraan" `labelSmall` (`:57-66`)

---

## 9. Model & Enum

### 9.1 `ViolationModel` (`lib/models/violation_model.dart`, 109 baris)

**Enum `VehicleType { motorcycle, car, unknown }`** (`:1`) + extension (`:3-15`):
- `label` → "Motor" / "Mobil" / "Tidak diketahui"
- `apiValue` → `"motorcycle" / "car" / "unknown"` (kontrak serialisasi masa depan)

**Enum `ViolationStatus { pending, verified, invalid }`** (`:17`) + extension (`:19-33`):
- `label` → "Menunggu Verifikasi" / "Terverifikasi" / "Tidak Valid"
- `shortLabel` → "Menunggu" / "Terverifikasi" / "Tidak Valid"
- `apiValue => name`

**`BoundingBox` (`:35-50`):** `x, y, width, height` (double ternormalisasi 0–1); turunan `right => x+width` (`:48`), `bottom => y+height` (`:49`). Tanpa copyWith.

**`ViolationModel` (`:52-109`), immutable:**

| Field | Tipe | Wajib? |
|---|---|---|
| `id` | String | ✅ |
| `vehicleType` | `VehicleType` | ✅ |
| `occurredAt` | DateTime | ✅ |
| `location` | String | ✅ |
| `cameraName` | String | ✅ |
| `status` | `ViolationStatus` | ✅ |
| `confidence` | double | ✅ |
| `boundingBox` | `BoundingBox` | ✅ |
| `plateNumber` | String? | ❌ |
| `originalImageUrl` | String? | ❌ |
| `detectionImageUrl` | String? | ❌ |
| `officerNote` | String? | ❌ |

- `copyWith` (`:81-108`) mencakup semua kecuali `id`.
- **Tidak ada `toJson/fromJson`** — serialisasi disiapkan lewat `apiValue`.
- Formatting confidence dilakukan di UI: `(_conf * 100).round()`.

### 9.2 `UserModel` (`lib/models/user_model.dart`, 42 baris)

- Field: `id, name, email, role` (wajib), `avatarUrl?`, `token?` (`:11-16`)
- **Turunan `initials` (`:18-24`):** split nama per spasi; 1 kata → huruf pertama; ≥2 → huruf pertama kata pertama + kata terakhir, uppercase; fallback `'P'`
- `copyWith` (`:26-41`): name/email/role/avatarUrl/token (id tetap)

### 9.3 `DetectionModel` & `MonitoringSnapshot` (`lib/models/detection_model.dart`, 48 baris)

- **`DetectionModel` (`:3-19`):** `id, vehicleType, confidence, boundingBox, isInBusway, detectedAt` — semua wajib, **tanpa copyWith**
- **`MonitoringSnapshot` (`:21-48`):** `cameraId, cameraName, isOnline, detections, fps, hasViolationAlert, violationMessage?, updatedAt`
  - Turunan: `motorcycleCount` (`:42-44`), `carCount` (`:46-47`)

### 9.4 `CameraStatusModel` (`lib/models/camera_status_model.dart`, 25 baris)

- Field: `id, name, location, isOnline, lastSeen`
- `copyWith({bool? isOnline, DateTime? lastSeen})` (`:16-24`) — hanya dua field itu yang bisa diubah

### 9.5 `NotificationModel` (`lib/models/notification_model.dart`, 41 baris)

- **Enum `NotificationCategory { violation, camera, system }`** (`:1`) + `label` → "Pelanggaran"/"Kamera"/"Sistem" (`:3-9`)
- Field: `id, title, message, category, createdAt` (wajib); **`isRead = false` default** (`:18`); `violationId?` (kunci deep-link)
- `copyWith({bool? isRead})` (`:30-40`)

### 9.6 Model Statistik (`lib/models/statistics_model.dart`, 59 baris)

- **`ChartPoint` (`:4-9`):** `label` (String), `value` (double)
- **`DashboardData` (`:11-35`):** `totalViolations, todayViolations, motorcycleCount, carCount, verifiedCount, pendingCount, weeklyTrend (List<ChartPoint>), recentViolations, cameras, serverOnline`
- **`StatisticsData` (`:37-59`):** `daily, weekly, monthly (List<ChartPoint>)`, `totalDetected, totalViolations, verified, pending, motorcycle, car`

---

## 10. Validasi & Pesan Error

### 10.1 Validators (`lib/core/utils/validators.dart`, 45 baris)

| Method | Aturan | Pesan | Baris |
|---|---|---|---|
| `email` | wajib; regex `^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$` | "Email wajib diisi" / "Format email tidak valid" | `:6-11` |
| `password` | wajib; min 8 karakter | "Password wajib diisi" / "Password minimal 8 karakter" | `:13-18` |
| `required(value, label)` | tidak kosong | "`label` wajib diisi" | `:20-23` |
| `newPassword` | aturan password + **dilarang == `etle12345`** | "Password baru tidak boleh sama dengan password lama" | `:25-34` |
| `confirmPassword` | wajib; harus sama | "Konfirmasi password wajib diisi" / "Konfirmasi password tidak cocok" | `:36-44` |

### 10.2 Pesan Error per Konteks

| Konteks | Pesan | Sumber |
|---|---|---|
| Login salah kredensial | "Email atau password salah. Gunakan akun demo yang tersedia." | `mock_auth_service.dart:26-28` |
| Login gagal jaringan | "Tidak dapat terhubung ke server. Coba lagi." | `app_provider.dart:65` |
| Password saat ini salah | "Password saat ini tidak sesuai." | `app_provider.dart:105` |
| Dashboard gagal | "Gagal memuat ringkasan dashboard." | `dashboard_provider.dart:31` |
| Daftar pelanggaran gagal | "Gagal memuat data pelanggaran." | `violation_provider.dart:66` |
| Muat lebih banyak gagal | "Gagal memuat data berikutnya." | `violation_provider.dart:94` |
| ID tidak ditemukan | "Data pelanggaran tidak ditemukan." | `mock_violation_service.dart:68` |
| Statistik gagal | "Gagal memuat statistik." | `statistics_provider.dart:49` |
| Kamera gagal | "Gagal memuat status kamera." | `monitoring_provider.dart:56` |
| Koneksi monitoring putus | "Koneksi monitoring terputus." | `monitoring_provider.dart:77` |
| Notifikasi gagal | "Gagal memuat notifikasi." | `notification_provider.dart:32` |
| Gagal tandai notifikasi | "Gagal memperbarui notifikasi." / "Gagal menandai notifikasi." | `notification_screen.dart:197,179` |
| Verifikasi sukses | "Pelanggaran berhasil diverifikasi." | `violation_detail_screen.dart:279` |
| Tolak sukses | "Data ditandai sebagai tidak valid." | `violation_detail_screen.dart:280` |
| Verifikasi gagal | "Gagal memperbarui status. Coba lagi." | `violation_detail_screen.dart:282` |
| Catatan sukses | "Catatan berhasil disimpan." | `violation_detail_screen.dart:310` |
| Catatan gagal | "Gagal menyimpan catatan." | `violation_detail_screen.dart:312` |
| Profil diperbarui | "Profil berhasil diperbarui." | `profile_screen.dart:191` |
| Password diubah | "Password berhasil diubah." / "Gagal mengubah password. Coba lagi." | `profile_screen.dart:262,267` |
| Logout dibatalkan/dikonfirmasi | (tanpa snackbar — langsung navigasi) | `profile_screen.dart:414-444` |
| Route tanpa argumen | "Data pelanggaran tidak tersedia." | `app_router.dart:60-87` |
| Route tak dikenal | "Halaman tidak ditemukan" + "Kembali ke Login" | `app_router.dart:89-106` |

### 10.3 Kredensial Demo (`lib/core/constants/app_strings.dart:4-7`)

```
Email    : petugas@etle.id
Password : etle12345
Nama     : Petugas ETLE
Role     : Petugas Verifikasi
ID       : USR-001
```

---

## 11. Flowchart

### 11.1 Autentikasi

```mermaid
flowchart TD
    A[App Start · main.dart] --> B[Load .env]
    B --> C[EtleApp · MultiProvider]
    C --> D[Route /splash]
    D --> E[AppProvider.bootstrap]
    E --> F{restoreSession ada token?}
    F -->|ya| G[status = authenticated]
    F -->|tidak / error| H[status = unauthenticated]
    G --> I[Tunggu min 1500 ms]
    H --> I
    I --> J{isAuthenticated?}
    J -->|ya| K[pushReplacement /main]
    J -->|tidak| L[pushReplacement /login]
    L --> M[Form Login]
    M --> N{validate email + password}
    N -->|invalid| O[InlineErrorBanner per field]
    N -->|valid| P[AppProvider.login]
    P --> Q{service login}
    Q -->|sukses + rememberMe| R[Simpan 4 key ke SharedPreferences]
    Q -->|AuthException| S[Banner: Email atau password salah]
    R --> K
    S --> M
    K --> T[MainShell · IndexedStack]
    T --> U[Profil → Keluar]
    U --> V{Konfirmasi AlertDialog}
    V -->|Batal| T
    V -->|Keluar| W[logout: hapus prefs, tabIndex=0]
    W --> X[pushNamedAndRemoveUntil /login]
```

### 11.2 Verifikasi Pelanggaran

```mermaid
flowchart TD
    A[Daftar Pelanggaran] -->|tap kartu| B[push /violation-detail]
    B --> C[Tampilkan bukti + info + action bar]
    C --> D{Aksi petugas}
    D -->|Verifikasi| E[Dialog konfirmasi]
    D -->|Tidak Valid| E
    D -->|Tambah Catatan| F[Dialog input catatan]
    D -->|Foto Asli / Hasil Deteksi| G[Toggle segmented 180ms]
    E -->|Simpan| H[_isSubmitting = true]
    F -->|Simpan Catatan| H
    H --> I[ViolationProvider.updateStatus]
    I --> J[Mock verify · delay 450ms]
    J --> K[Mutasi list in-memory]
    K --> L[update lokal copyWith]
    L --> M[DashboardProvider.load refresh]
    M --> N[Snackbar sukses]
    N --> O[_isSubmitting = false]
    O --> P[pop → refresh daftar + dashboard]
    J -->|throw| Q[Snackbar gagal]
    Q --> O
```

### 11.3 Polling Live Monitoring

```mermaid
flowchart TD
    A[Tab Live aktif tabIndex==1] --> B[MonitoringProvider.start]
    B --> C[_loadCameras · 200ms]
    C --> D[Pilih kamera pertama]
    D --> E[_fetchSnapshot · 180ms]
    E --> F[Timer.periodic 3 detik]
    F -->|tiap tick| G[refresh → fetchSnapshot baru]
    G --> H[Box bergerak · fps 24-26 · tick+1]
    H --> F
    F -->|tap chip kamera| I[selectCamera]
    I --> J[Clear snapshot → skeleton]
    J --> G
    F -->|pindah tab / dispose| K[stop → cancel timer]
```

### 11.4 Deep-Link Notifikasi

```mermaid
flowchart TD
    A[Dashboard tap lonceng] --> B[push /notifications]
    B --> C{State}
    C -->|error kosong| D[AppErrorView + retry]
    C -->|loading kosong| E[ListSkeleton 4]
    C -->|kosong| F[EmptyView]
    C -->|ada data| G[Group: Hari ini / Kemarin / Tanggal]
    G --> H{Tap tile}
    H -->|belum read| I[markRead · 120ms]
    H -->|sudah read| J{violationId?}
    I --> J
    J -->|ada| K[1. pop /notifications]
    K --> L[2. ViolationProvider.search ETLE-2026-xxxx]
    L --> M[3. AppProvider.setTab 2]
    M --> N[Layar Data · search terisi → 1 hasil]
    J -->|tidak ada| O[Tetap di halaman]
    G --> P[Tandai semua → markAllRead]
```

---

## 12. Temuan & Catatan Teknis

### 12.1 Gap / Backlog Teknis

| # | Temuan | Bukti | Dampak |
|---|---|---|---|
| 1 | **`AppConfig.useMock`, `apiBaseUrl`, `websocketUrl` adalah config mati** — tidak pernah dibaca di `lib/`; mock di-hardcode di `app.dart:28-32` | grep hanya menemukan `AppConfig.mockDelay` | Penggantian ke backend nyata tetap harus edit `app.dart`, bukan `.env` |
| 2 | **Guard auth lunak** — tidak ada redirect route-level; `/main` bisa diakses langsung tanpa auth; `MainShell` tidak mengecek `isAuthenticated` | `app_router.dart:12-31` | Celah keamanan navigasi (minor untuk prototype) |
| 3 | **`http` & `web_socket_channel` belum dipakai** — tidak ada klien HTTP/WS nyata | `pubspec.yaml:40-41` | Monitoring pakai polling 3 detik, bukan stream |
| 4 | **State tidak persisten kecuali sesi auth** — filter pelanggaran, periode statistik, `tabIndex`, edit profil hilang saat restart | tidak ada penyimpanan di provider selain `MockAuthService` | UX: user harus set ulang filter |
| 5 | **`changePassword` ada di `AppProvider`, bukan `AuthService`** — mock inline, bypass abstraksi service | `app_provider.dart:99-110` | Melanggar pola layer yang dipakai metode lain |
| 6 | **`DashboardData.weeklyTrend` diisi `MockData.dailyTrend()`** — nama field vs isi tidak konsisten (7 titik harian, bukan mingguan) | `mock_statistics_service.dart:41` | Membingungkan saat integrasi API |
| 7 | **`AppProvider.updateProfile` tidak persist** ke SharedPreferences — beda dengan login yang menyimpan | `app_provider.dart:92-97` | Edit profil hilang setelah restart |
| 8 | **Aksi "Statistik" di dashboard menuju tab Data, bukan tab Statistik** — label vs tujuan tidak match | `dashboard_screen.dart:78` (`setTab(2)`) | Potensi kebingungan pengguna |
| 9 | **`intl` & `google_fonts` terdeclare tapi tidak dipakai** — formatter tanggal manual, font lokal | `date_formatter.dart`, `app_typography.dart:6` | Dependensi berlebih |
| 10 | **Test masih bawaan** (`counter` template) — tidak ada test logika/ UI | `test/widget_test.dart` | Tidak ada jaminan regresi |
| 11 | **`hasViolationAlert` selalu `true`** di mock monitoring (deteksi 2 & 3 selalu di busway) | `mock_monitoring_service.dart:82` | Alert tidak pernah "tenang" di demo |
| 12 | **`serverOnline` selalu `true`** di dashboard | `mock_statistics_service.dart:44` | Status server tidak pernah berubah |

### 12.2 Pola Desain yang Konsisten (dipatuhi di seluruh kode)

1. **Triad state** (error→skeleton→empty→konten) di semua layar data.
2. **Pesan error berbahasa Indonesia** dengan fallback generik di setiap `catch`.
3. **Semua aksi butuh loading** memakai `isLoading` → spinner di tombol yang sama.
4. **Refresh silang** setelah mutasi data (detail → dashboard).
5. **Animasi micro-interaction** seragam: 180 ms (toggle/chip), 220 ms (nav pill), 260/220 ms (route), 900 ms (skeleton/splash).
6. **Token desain tunggal** — tidak ada warna/ukuran hardcode di luar `core/constants` dan `core/theme` (kecuali override kasual `fontSize` per layar).
7. **Aksesibilitas** — `Semantics(selected, button, label)` di nav, tooltip pada ikon aksi, `TickerMode` untuk hemat baterai.

### 12.3 Tips untuk Pengembangan Lanjutan

- **Menambah layar:** tambah path di `app_routes.dart` → case di `app_router.dart` → layar baru; gunakan `_page()` agar transisi konsisten.
- **Menambah state:** ikuti pola provider (field privat + getter + try/catch 2 lapis + `finally notify`).
- **Menyambung backend:** buat implementasi nyata dari 5 interface di `lib/services/`, ganti instansiasi di `app.dart:28-32`, aktifkan `USE_MOCK` sebagai sakelar.
- **Mengubah tema:** cukup sentuh `app_colors.dart` + `app_typography.dart` + `app_theme.dart` — seluruh layar mengikuti.

---

*Dokumen ini dihasilkan dari pemindaian seluruh kode sumber `lib/` (50 file, 8.067 baris Dart) — referensi `file:baris` mengacu pada kondisi kode saat dokumentasi dibuat.*
