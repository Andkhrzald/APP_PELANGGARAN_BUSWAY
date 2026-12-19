import 'dart:convert';

import 'package:etle_smart_detection/models/simulation_model.dart';
import 'package:etle_smart_detection/models/violation_model.dart';
import 'package:etle_smart_detection/providers/roi_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _squareRoi = [
  SimulationPoint(0.1, 0.1),
  SimulationPoint(0.9, 0.1),
  SimulationPoint(0.9, 0.9),
  SimulationPoint(0.1, 0.9),
];

const _centerRoi = [
  SimulationPoint(0.4, 0.4),
  SimulationPoint(0.6, 0.4),
  SimulationPoint(0.6, 0.6),
  SimulationPoint(0.4, 0.6),
];

SimulationBox _box({
  String className = 'car',
  double x = 0.45,
  double y = 0.45,
  double width = 0.1,
  double height = 0.1,
}) {
  final type = switch (className) {
    'motorcycle' || 'bicycle' => VehicleType.motorcycle,
    'car' || 'truck' || 'bus' => VehicleType.car,
    _ => VehicleType.unknown,
  };
  return SimulationBox(
    className: className,
    vehicleType: type,
    confidence: 0.9,
    x: x,
    y: y,
    width: width,
    height: height,
    inRoi: false,
    violation: false,
  );
}

SimulationCamera _camera({
  List<SimulationPoint> roi = _squareRoi,
  List<SimulationSample> samples = const [],
  int width = 768,
  int height = 432,
  double displayCropTop = 0,
  double displayCropHeight = 1,
}) {
  return SimulationCamera(
    id: 'CAM-1',
    name: 'Kamera Uji',
    location: 'Lokasi Uji',
    videoAsset: 'assets/videos/uji.mp4',
    fps: 5,
    durationMs: 1000,
    width: width,
    height: height,
    roi: roi,
    samples: samples,
    events: const [],
    displayCropTop: displayCropTop,
    displayCropHeight: displayCropHeight,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('geometri ROI', () {
    test('titik di dalam, di tepi, dan di luar poligon', () {
      expect(
        isPointInPolygon(const SimulationPoint(0.5, 0.5), _squareRoi),
        isTrue,
      );
      expect(
        isPointInPolygon(const SimulationPoint(0.1, 0.5), _squareRoi),
        isTrue,
      );
      expect(
        isPointInPolygon(const SimulationPoint(0.9, 0.9), _squareRoi),
        isTrue,
      );
      expect(
        isPointInPolygon(const SimulationPoint(0.05, 0.5), _squareRoi),
        isFalse,
      );
      expect(
        isPointInPolygon(const SimulationPoint(1.2, 1.2), _squareRoi),
        isFalse,
      );
    });

    test('poligon kurang dari tiga titik selalu di luar', () {
      expect(
        isPointInPolygon(const SimulationPoint(0.5, 0.5), const [
          SimulationPoint(0, 0),
          SimulationPoint(1, 1),
        ]),
        isFalse,
      );
    });

    test('validasi luas dan jumlah titik ROI', () {
      expect(polygonArea(_squareRoi), closeTo(0.64, 1e-9));
      expect(isValidRoi(_squareRoi), isTrue);
      expect(
        isValidRoi(const [
          SimulationPoint(0.1, 0.1),
          SimulationPoint(0.2, 0.2),
          SimulationPoint(0.3, 0.3),
        ]),
        isFalse,
      );
      expect(isValidRoi([_squareRoi.first, _squareRoi[1]]), isFalse);
    });
  });

  group('evaluasi ulang box terhadap ROI', () {
    test('mobil, motor, dan truk di ROI adalah pelanggaran', () {
      for (final className in ['car', 'motorcycle', 'truck']) {
        final result = _box(className: className).evaluateRoi(_centerRoi);
        expect(result.inRoi, isTrue, reason: className);
        expect(result.violation, isTrue, reason: className);
      }
    });

    test('bus di ROI terdeteksi tetapi bukan pelanggaran', () {
      final result = _box(className: 'bus').evaluateRoi(_centerRoi);
      expect(result.inRoi, isTrue);
      expect(result.violation, isFalse);
    });

    test('sepeda di ROI bukan pelanggaran', () {
      final result = _box(className: 'bicycle').evaluateRoi(_centerRoi);
      expect(result.inRoi, isTrue);
      expect(result.violation, isFalse);
    });

    test('kendaraan di luar ROI bukan pelanggaran', () {
      final result = _box(
        x: 0.0,
        y: 0.0,
        width: 0.1,
        height: 0.1,
      ).evaluateRoi(_centerRoi);
      expect(result.inRoi, isFalse);
      expect(result.violation, isFalse);
    });

    test('ROI tidak valid tidak menghasilkan pelanggaran', () {
      final result = _box().evaluateRoi(const [
        SimulationPoint(0.2, 0.2),
        SimulationPoint(0.3, 0.3),
      ]);
      expect(result.inRoi, isFalse);
      expect(result.violation, isFalse);
    });

    test('boxesAt memilih sampel lalu menghitung ulang status ROI', () {
      final camera = _camera(
        samples: [
          SimulationSample(tMs: 0, boxes: [_box(className: 'car')]),
          SimulationSample(tMs: 1000, boxes: [_box(className: 'bus')]),
        ],
      );
      final carBoxes = camera.boxesAt(0, _centerRoi);
      expect(carBoxes.single.inRoi, isTrue);
      expect(carBoxes.single.violation, isTrue);

      final busBoxes = camera.boxesAt(1000, _centerRoi);
      expect(busBoxes.single.inRoi, isTrue);
      expect(busBoxes.single.violation, isFalse);

      final outsideBoxes = camera.boxesAt(0, const []);
      expect(outsideBoxes.single.violation, isFalse);
    });
  });

  group('viewport crop 16:9', () {
    test('kamera native memakai rasio dan koordinat asli', () {
      final camera = _camera();
      expect(camera.hasDisplayCrop, isFalse);
      expect(camera.displayAspectRatio, closeTo(768 / 432, 1e-9));
      expect(camera.displayVerticalAlignment, 0);
      const point = SimulationPoint(0.4, 0.6);
      expect(camera.toViewPoint(point), point);
      expect(camera.toSourcePoint(point), point);
    });

    test('crop 16:9 portrait memetakan titik bolak-balik', () {
      const cropTop = 0.5;
      const cropHeight = 0.31640625;
      final camera = _camera(
        width: 720,
        height: 1280,
        displayCropTop: cropTop,
        displayCropHeight: cropHeight,
      );
      expect(camera.hasDisplayCrop, isTrue);
      expect(camera.displayAspectRatio, closeTo(16 / 9, 1e-4));
      expect(
        camera.displayVerticalAlignment,
        closeTo(2 * cropTop / (1 - cropHeight) - 1, 1e-9),
      );

      const source = SimulationPoint(0.35, 0.66);
      final view = camera.toViewPoint(source);
      expect(view.x, closeTo(0.35, 1e-9));
      expect(view.y, closeTo((0.66 - cropTop) / cropHeight, 1e-9));

      final back = camera.toSourcePoint(view);
      expect(back.x, closeTo(source.x, 1e-9));
      expect(back.y, closeTo(source.y, 1e-9));
    });

    test('fromJson membaca displayCropTop dan displayCropHeight', () {
      final dataset = SimulationDataset.fromJson({
        'cameras': [
          {
            'id': 'CAM-X',
            'name': 'Kamera X',
            'location': 'Lokasi X',
            'videoAsset': 'assets/videos/x.mp4',
            'fps': 5,
            'durationMs': 1000,
            'width': 720,
            'height': 1280,
            'roi': [
              [0.0, 0.5],
              [1.0, 0.5],
              [1.0, 0.8],
            ],
            'samples': <Object>[],
            'events': <Object>[],
            'displayCropTop': 0.491797,
            'displayCropHeight': 0.316406,
          },
        ],
        'events': <Object>[],
      });
      final camera = dataset.cameras.single;
      expect(camera.displayCropTop, closeTo(0.491797, 1e-9));
      expect(camera.displayCropHeight, closeTo(0.316406, 1e-9));
      expect(camera.hasDisplayCrop, isTrue);
      expect(camera.displayAspectRatio, closeTo(16 / 9, 1e-3));
    });
  });

  group('RoiProvider', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('menyimpan, memuat ulang, dan mereset override ROI', () async {
      final camera = _camera();
      final provider = RoiProvider();
      await provider.load();
      expect(provider.isCustomized(camera.id), isFalse);
      expect(provider.roiFor(camera), camera.roi);

      await provider.saveRoi(camera.id, _centerRoi);
      expect(provider.isCustomized(camera.id), isTrue);
      expect(provider.roiFor(camera), _centerRoi);

      final reloaded = RoiProvider();
      await reloaded.load();
      expect(reloaded.isCustomized(camera.id), isTrue);
      expect(reloaded.roiFor(camera).length, _centerRoi.length);
      expect(reloaded.roiFor(camera).first.x, closeTo(0.4, 1e-6));
      expect(reloaded.roiFor(camera).first.y, closeTo(0.4, 1e-6));

      await reloaded.resetRoi(camera.id);
      expect(reloaded.isCustomized(camera.id), isFalse);
      expect(reloaded.roiFor(camera), camera.roi);

      final afterReset = RoiProvider();
      await afterReset.load();
      expect(afterReset.isCustomized(camera.id), isFalse);
    });

    test('menolak ROI tidak valid tanpa mengubah override', () async {
      final camera = _camera();
      final provider = RoiProvider();
      await provider.load();
      await provider.saveRoi(camera.id, _centerRoi);

      await expectLater(
        provider.saveRoi(camera.id, const [SimulationPoint(0, 0)]),
        throwsArgumentError,
      );
      expect(provider.roiFor(camera), _centerRoi);
    });

    test('data tersimpan rusak diabaikan dan kembali ke ROI default', () async {
      final camera = _camera();
      SharedPreferences.setMockInitialValues({
        RoiProvider.storageKey: '{bukan json',
      });
      final provider = RoiProvider();
      await provider.load();
      expect(provider.isCustomized(camera.id), isFalse);
      expect(provider.roiFor(camera), camera.roi);

      SharedPreferences.setMockInitialValues({
        RoiProvider.storageKey: jsonEncode({
          camera.id: [
            [0.1, 0.1],
            [0.2, 0.2],
          ],
          'CAM-LAIN': [
            [0.1, 0.1],
            [0.9, 0.1],
            [0.9, 0.9],
            [0.1, 0.9],
          ],
        }),
      });
      final second = RoiProvider();
      await second.load();
      expect(second.isCustomized(camera.id), isFalse);
      expect(second.isCustomized('CAM-LAIN'), isTrue);
    });
  });
}
