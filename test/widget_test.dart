import 'package:etle_smart_detection/app.dart';
import 'package:etle_smart_detection/models/simulation_model.dart';
import 'package:etle_smart_detection/models/violation_model.dart';
import 'package:etle_smart_detection/screens/profile/profile_screen.dart';
import 'package:etle_smart_detection/screens/settings/help_screen.dart';
import 'package:etle_smart_detection/services/demo/demo_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> bootToLogin(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dataset = await tester.runAsync(_loadTestDataset);
    await tester.pumpWidget(
      EtleApp(demoData: dataset ?? SimulationDataset.empty),
    );
    await tester.pump();
    expect(find.text('PantauBusway'), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang kembali'), findsOneWidget);
  }

  testWidgets('aplikasi menampilkan splash lalu login tanpa kredensial demo', (
    tester,
  ) async {
    await bootToLogin(tester);
    expect(find.text('Masuk ke akun'), findsOneWidget);
    expect(find.text('Lupa password?'), findsOneWidget);
    expect(find.text('Akun demo'), findsNothing);
    expect(find.text('Isi otomatis'), findsNothing);
  });

  testWidgets('login dengan email dan password bebas membuka live monitoring', (
    tester,
  ) async {
    await bootToLogin(tester);
    await _login(tester);

    expect(find.text('Live Monitoring'), findsOneWidget);
    expect(find.text('Simulasi YOLOv8 • Video demo'), findsOneWidget);
    expect(find.text('Sudirman'), findsOneWidget);
    expect(find.text('Thamrin'), findsOneWidget);
    expect(find.text('Slipi'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan Hari Ini'), findsOneWidget);

    await tester.tap(find.text('Data'));
    await tester.pumpAndSettle();
    expect(find.text('Data Pelanggaran'), findsOneWidget);
    expect(find.textContaining('ETLE-2026-'), findsWidgets);
  });

  testWidgets('detail pelanggaran menampilkan bukti snapshot simulasi', (
    tester,
  ) async {
    await bootToLogin(tester);
    await _login(tester);

    await tester.tap(find.text('Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('ETLE-2026-').first);
    await tester.pumpAndSettle();

    expect(find.text('Detail Pelanggaran'), findsOneWidget);
    expect(find.text('Foto Asli'), findsOneWidget);
    expect(find.text('Hasil Deteksi'), findsOneWidget);
    expect(find.text('BUKTI'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
  });

  testWidgets('profil menampilkan menu standar dan halaman informasi', (
    tester,
  ) async {
    await bootToLogin(tester);
    await _login(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    final profileScrollable = find
        .descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    expect(find.text('Edit Profil'), findsOneWidget);
    expect(find.text('Ubah Password'), findsOneWidget);

    await _openProfileMenu(tester, profileScrollable, 'Pengaturan Aplikasi');
    expect(find.text('Putar otomatis video live'), findsOneWidget);
    expect(find.text('Overlay deteksi'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await _openProfileMenu(tester, profileScrollable, 'Tentang Aplikasi');
    expect(find.text('Tentang PantauBusway'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await _openProfileMenu(tester, profileScrollable, 'Pusat Bantuan');
    final helpScrollable = find
        .descendant(
          of: find.byType(HelpScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Pertanyaan Umum (FAQ)'),
      200,
      scrollable: helpScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan Umum (FAQ)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await _openProfileMenu(tester, profileScrollable, 'Kebijakan Privasi');
    expect(find.text('Pendahuluan'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await _openProfileMenu(tester, profileScrollable, 'Syarat & Ketentuan');
    expect(find.text('Penerimaan Ketentuan'), findsOneWidget);
  });

  testWidgets('editor ROI dapat dibuka, dibatalkan, dan disimpan', (
    tester,
  ) async {
    await bootToLogin(tester);
    await _login(tester);

    expect(find.text('Atur ROI'), findsOneWidget);
    await tester.tap(find.text('Atur ROI'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Mode Atur ROI'), findsOneWidget);
    expect(find.text('Simpan ROI'), findsOneWidget);
    expect(find.text('Reset default'), findsOneWidget);
    expect(find.text('Hapus titik'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Atur ROI'), findsOneWidget);
    expect(find.text('Simpan ROI'), findsNothing);

    await tester.tap(find.text('Atur ROI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan ROI'));
    await tester.pumpAndSettle();

    expect(find.text('Simpan ROI'), findsNothing);
    expect(find.textContaining('berhasil disimpan'), findsOneWidget);
  });

  testWidgets('edit profil menyimpan perubahan nama', (tester) async {
    await bootToLogin(tester);
    await _login(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit Profil'));
    await tester.pumpAndSettle();

    final nameField = find.byType(TextFormField).first;
    await tester.enterText(nameField, 'Petugas Uji Coba');
    await tester.ensureVisible(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Petugas Uji Coba'), findsOneWidget);
  });
}

Future<SimulationDataset> _loadTestDataset() async {
  final loaded = await DemoRepository().load();
  if (loaded.events.isNotEmpty || loaded.cameras.isEmpty) return loaded;
  final camera = loaded.cameras.first;
  final boxes = camera.samples.expand((sample) => sample.boxes).toList();
  final box = boxes.isNotEmpty
      ? boxes.first
      : const SimulationBox(
          className: 'car',
          vehicleType: VehicleType.car,
          confidence: 0.9,
          x: 0.2,
          y: 0.2,
          width: 0.2,
          height: 0.2,
          inRoi: true,
          violation: true,
        );
  return SimulationDataset(
    cameras: loaded.cameras,
    events: [
      SimulationEvent(
        id: 'ETLE-2026-0001',
        cameraId: camera.id,
        className: 'car',
        vehicleType: VehicleType.car,
        confidence: 0.91,
        startMs: 0,
        endMs: 1000,
        box: box,
        snapshotAsset: 'assets/demo/snapshots/contoh.jpg',
      ),
    ],
  );
}

Future<void> _openProfileMenu(
  WidgetTester tester,
  Finder scrollable,
  String label,
) async {
  final finder = find.text(label);
  await tester.scrollUntilVisible(finder, 160, scrollable: scrollable);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.at(0), 'petugas@pantaubusway.id');
  await tester.enterText(fields.at(1), 'etle12345');
  await tester.pump();

  await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Masuk'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}
