import '../../models/camera_status_model.dart';
import '../../models/notification_model.dart';
import '../../models/statistics_model.dart';
import '../../models/user_model.dart';

abstract final class MockData {
  static const user = UserModel(
    id: 'USR-001',
    name: 'Petugas PantauBusway',
    email: 'petugas@pantaubusway.id',
    role: 'Petugas Verifikasi',
    token: 'mock-session-token',
  );

  static List<CameraStatusModel> createCameras() {
    final now = DateTime.now();
    return [
      CameraStatusModel(
        id: 'CAM-SUDIRMAN-01',
        name: 'Kamera Sudirman',
        location: 'Simulasi - Jl. Sudirman',
        isOnline: true,
        lastSeen: now,
      ),
      CameraStatusModel(
        id: 'CAM-THAMRIN-02',
        name: 'Kamera Thamrin',
        location: 'Simulasi - Jl. Thamrin',
        isOnline: true,
        lastSeen: now,
      ),
      CameraStatusModel(
        id: 'CAM-SLIPI-03',
        name: 'Kamera Slipi',
        location: 'Simulasi - Jl. Slipi',
        isOnline: true,
        lastSeen: now,
      ),
    ];
  }

  static List<NotificationModel> createNotifications({
    int violationCount = 48,
  }) {
    final now = DateTime.now();
    return [
      NotificationModel(
        id: 'NTF-001',
        title: 'Indikasi pelanggaran baru',
        message:
            'Kendaraan roda empat terdeteksi berada di jalur busway '
            'Simulasi Jl. Sudirman.',
        category: NotificationCategory.violation,
        createdAt: now.subtract(const Duration(minutes: 12)),
        violationId: 'ETLE-2026-0001',
      ),
      NotificationModel(
        id: 'NTF-002',
        title: 'Data menunggu verifikasi',
        message:
            'Terdapat $violationCount data indikasi pelanggaran '
            'menunggu pemeriksaan.',
        category: NotificationCategory.system,
        createdAt: now.subtract(const Duration(minutes: 40)),
      ),
      NotificationModel(
        id: 'NTF-003',
        title: 'Kamera simulasi aktif',
        message: 'Tiga video simulasi berhasil dimuat: Sudirman, Thamrin, dan Slipi.',
        category: NotificationCategory.camera,
        createdAt: now.subtract(const Duration(minutes: 58)),
      ),
      NotificationModel(
        id: 'NTF-004',
        title: 'Indikasi pelanggaran baru',
        message:
            'Kendaraan terdeteksi berada di jalur busway '
            'Simulasi Jl. Thamrin.',
        category: NotificationCategory.violation,
        createdAt: now.subtract(const Duration(hours: 3)),
        isRead: true,
        violationId: 'ETLE-2026-0042',
      ),
      NotificationModel(
        id: 'NTF-005',
        title: 'Sinkronisasi selesai',
        message: 'Data deteksi simulasi berhasil dimuat ke aplikasi.',
        category: NotificationCategory.system,
        createdAt: now.subtract(const Duration(days: 1)),
        isRead: true,
      ),
    ];
  }

  static List<ChartPoint> dailyTrend() {
    final now = DateTime.now();
    const values = [4.0, 7.0, 5.0, 9.0, 6.0, 8.0, 11.0];
    return List.generate(7, (index) {
      final date = now.subtract(Duration(days: 6 - index));
      return ChartPoint(label: _weekday(date.weekday), value: values[index]);
    });
  }

  static List<ChartPoint> weeklyTrend() {
    return const [
      ChartPoint(label: 'Minggu 1', value: 26),
      ChartPoint(label: 'Minggu 2', value: 34),
      ChartPoint(label: 'Minggu 3', value: 29),
      ChartPoint(label: 'Minggu 4', value: 41),
    ];
  }

  static List<ChartPoint> monthlyTrend() {
    final now = DateTime.now();
    const values = [78.0, 92.0, 64.0, 110.0, 96.0, 124.0];
    return List.generate(6, (index) {
      final date = DateTime(now.year, now.month - 5 + index);
      return ChartPoint(label: _shortMonth(date.month), value: values[index]);
    });
  }

  static String _weekday(int weekday) =>
      const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][weekday - 1];

  static String _shortMonth(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ][month - 1];
}
