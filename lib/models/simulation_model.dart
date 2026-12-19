import '../models/camera_status_model.dart';
import '../models/violation_model.dart';

class SimulationPoint {
  const SimulationPoint(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is SimulationPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

bool isPointInPolygon(SimulationPoint point, List<SimulationPoint> polygon) {
  if (polygon.length < 3) return false;
  for (var index = 0; index < polygon.length; index++) {
    final start = polygon[index];
    final end = polygon[(index + 1) % polygon.length];
    if (_isPointOnSegment(point, start, end)) return true;
  }
  var inside = false;
  for (
    var index = 0, previous = polygon.length - 1;
    index < polygon.length;
    previous = index++
  ) {
    final current = polygon[index];
    final prior = polygon[previous];
    final crossesVertical = (current.y > point.y) != (prior.y > point.y);
    if (!crossesVertical) continue;
    final intersectionX =
        (prior.x - current.x) * (point.y - current.y) / (prior.y - current.y) +
        current.x;
    if (point.x < intersectionX) inside = !inside;
  }
  return inside;
}

double polygonArea(List<SimulationPoint> polygon) {
  if (polygon.length < 3) return 0;
  var sum = 0.0;
  for (var index = 0; index < polygon.length; index++) {
    final current = polygon[index];
    final next = polygon[(index + 1) % polygon.length];
    sum += current.x * next.y - next.x * current.y;
  }
  return sum.abs() / 2;
}

bool isValidRoi(List<SimulationPoint> polygon) {
  if (polygon.length < 3 || polygon.length > 12) return false;
  for (final point in polygon) {
    if (!point.x.isFinite || !point.y.isFinite) return false;
    if (point.x < -1e-6 || point.x > 1 + 1e-6) return false;
    if (point.y < -1e-6 || point.y > 1 + 1e-6) return false;
  }
  return polygonArea(polygon) > 1e-6;
}

bool _isPointOnSegment(
  SimulationPoint point,
  SimulationPoint start,
  SimulationPoint end,
) {
  const epsilon = 1e-9;
  final cross =
      (point.y - start.y) * (end.x - start.x) -
      (point.x - start.x) * (end.y - start.y);
  if (cross.abs() > epsilon) return false;
  final dot =
      (point.x - start.x) * (end.x - start.x) +
      (point.y - start.y) * (end.y - start.y);
  if (dot < -epsilon) return false;
  final lengthSquared =
      (end.x - start.x) * (end.x - start.x) +
      (end.y - start.y) * (end.y - start.y);
  return dot <= lengthSquared + epsilon;
}

class SimulationBox {
  const SimulationBox({
    required this.className,
    required this.vehicleType,
    required this.confidence,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.inRoi,
    required this.violation,
    this.eventId,
  });

  static const Set<String> violationClasses = {'car', 'motorcycle', 'truck'};

  final String className;
  final VehicleType vehicleType;
  final double confidence;
  final double x;
  final double y;
  final double width;
  final double height;
  final bool inRoi;
  final bool violation;
  final String? eventId;

  String get label => switch (className) {
    'bicycle' => 'SEPEDA',
    'motorcycle' => 'MOTOR',
    'car' => 'MOBIL',
    'truck' => 'TRUK',
    'bus' => 'BUS',
    _ => className.toUpperCase(),
  };

  BoundingBox get boundingBox =>
      BoundingBox(x: x, y: y, width: width, height: height);

  SimulationPoint get center => SimulationPoint(x + width / 2, y + height / 2);

  bool get isBus => className == 'bus';

  bool get isMotorcycle => className == 'motorcycle' || className == 'bicycle';

  bool get isFourWheeler => className == 'car' || className == 'truck';

  SimulationBox evaluateRoi(List<SimulationPoint> roi) {
    final inside = isPointInPolygon(center, roi);
    return SimulationBox(
      className: className,
      vehicleType: vehicleType,
      confidence: confidence,
      x: x,
      y: y,
      width: width,
      height: height,
      inRoi: inside,
      violation: inside && violationClasses.contains(className),
      eventId: eventId,
    );
  }
}

class SimulationSample {
  const SimulationSample({required this.tMs, required this.boxes});

  final int tMs;
  final List<SimulationBox> boxes;
}

class SimulationEvent {
  const SimulationEvent({
    required this.id,
    required this.cameraId,
    required this.className,
    required this.vehicleType,
    required this.confidence,
    required this.startMs,
    required this.endMs,
    required this.box,
    required this.snapshotAsset,
  });

  final String id;
  final String cameraId;
  final String className;
  final VehicleType vehicleType;
  final double confidence;
  final int startMs;
  final int endMs;
  final SimulationBox box;
  final String snapshotAsset;
}

class SimulationCamera {
  const SimulationCamera({
    required this.id,
    required this.name,
    required this.location,
    required this.videoAsset,
    required this.fps,
    required this.durationMs,
    required this.width,
    required this.height,
    required this.roi,
    required this.samples,
    required this.events,
    this.displayCropTop = 0,
    this.displayCropHeight = 1,
  });

  final String id;
  final String name;
  final String location;
  final String videoAsset;
  final double fps;
  final int durationMs;
  final int width;
  final int height;
  final List<SimulationPoint> roi;
  final List<SimulationSample> samples;
  final List<SimulationEvent> events;
  final double displayCropTop;
  final double displayCropHeight;

  bool get hasDisplayCrop =>
      displayCropTop > 1e-9 || displayCropHeight < 1 - 1e-9;

  double get displayAspectRatio =>
      width / (height * displayCropHeight.clamp(0.01, 1.0));

  double get displayVerticalAlignment {
    if (!hasDisplayCrop || displayCropHeight >= 1 - 1e-9) return 0;
    return (2 * displayCropTop / (1 - displayCropHeight) - 1)
        .clamp(-1.0, 1.0)
        .toDouble();
  }

  SimulationPoint toViewPoint(SimulationPoint point) {
    if (!hasDisplayCrop) return point;
    return SimulationPoint(
      point.x,
      (point.y - displayCropTop) / displayCropHeight,
    );
  }

  SimulationPoint toSourcePoint(SimulationPoint point) {
    if (!hasDisplayCrop) return point;
    return SimulationPoint(
      point.x,
      displayCropTop + point.y * displayCropHeight,
    );
  }

  SimulationSample sampleAt(int positionMs) {
    if (samples.isEmpty) {
      return const SimulationSample(tMs: 0, boxes: []);
    }
    if (positionMs <= 0) return samples.first;
    if (positionMs >= durationMs) return samples.last;
    var low = 0;
    var high = samples.length - 1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      final current = samples[mid];
      if (current.tMs == positionMs) return current;
      if (current.tMs < positionMs) {
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    final before = samples[(low - 1).clamp(0, samples.length - 1)];
    final after = samples[low.clamp(0, samples.length - 1)];
    return (positionMs - before.tMs) <= (after.tMs - positionMs)
        ? before
        : after;
  }

  List<SimulationBox> boxesAt(int positionMs, List<SimulationPoint> roi) {
    final sample = sampleAt(positionMs);
    return sample.boxes
        .map((box) => box.evaluateRoi(roi))
        .toList(growable: false);
  }

  SimulationEvent? eventAt(String? eventId) {
    if (eventId == null) return null;
    return events.where((event) => event.id == eventId).firstOrNull;
  }

  CameraStatusModel toStatus(DateTime now) => CameraStatusModel(
    id: id,
    name: name,
    location: location,
    isOnline: true,
    lastSeen: now,
  );
}

class SimulationDataset {
  const SimulationDataset({required this.cameras, required this.events});

  final List<SimulationCamera> cameras;
  final List<SimulationEvent> events;

  static const empty = SimulationDataset(cameras: [], events: []);

  SimulationCamera? cameraById(String id) =>
      cameras.where((camera) => camera.id == id).firstOrNull;

  List<CameraStatusModel> cameraStatuses(DateTime now) =>
      cameras.map((camera) => camera.toStatus(now)).toList();

  List<ViolationModel> buildViolations({DateTime? now}) {
    final reference = now ?? DateTime.now();
    final total = events.length;
    final result = <ViolationModel>[];
    for (var index = 0; index < events.length; index++) {
      final event = events[index];
      final camera = cameraById(event.cameraId);
      final occurredAt = reference.subtract(
        Duration(minutes: (total - index) * 2),
      );
      result.add(
        ViolationModel(
          id: event.id,
          vehicleType: event.vehicleType,
          occurredAt: occurredAt,
          location: camera?.location ?? 'Simulasi jalur busway',
          cameraName: camera?.name ?? 'Kamera simulasi',
          status: ViolationStatus.pending,
          confidence: event.confidence,
          boundingBox: event.box.boundingBox,
          originalImageUrl: event.snapshotAsset,
          detectionImageUrl: event.snapshotAsset,
        ),
      );
    }
    return result;
  }

  factory SimulationDataset.fromJson(Map<String, dynamic> json) {
    final cameraPayload = (json['cameras'] as List<dynamic>? ?? const []);
    final cameras = cameraPayload
        .map((item) => _cameraFromJson(item as Map<String, dynamic>))
        .toList();
    final eventPayload = (json['events'] as List<dynamic>? ?? const []);
    final events = eventPayload
        .map((item) => _eventFromJson(item as Map<String, dynamic>))
        .toList();
    return SimulationDataset(cameras: cameras, events: events);
  }

  static SimulationCamera _cameraFromJson(Map<String, dynamic> json) {
    final samples = (json['samples'] as List<dynamic>? ?? const [])
        .map((item) => _sampleFromJson(item as Map<String, dynamic>))
        .toList();
    final events = (json['events'] as List<dynamic>? ?? const [])
        .map((item) => _eventFromJson(item as Map<String, dynamic>))
        .toList();
    final roi = (json['roi'] as List<dynamic>? ?? const [])
        .map(
          (item) => SimulationPoint(
            _toDouble((item as List<dynamic>)[0]),
            _toDouble(item[1]),
          ),
        )
        .toList();
    final rawCropTop = json['displayCropTop'];
    final rawCropHeight = json['displayCropHeight'];
    final rawHeight = rawCropHeight == null ? 1.0 : _toDouble(rawCropHeight);
    final cropHeight = rawHeight > 0 && rawHeight <= 1 ? rawHeight : 1.0;
    final cropTop = (rawCropTop == null ? 0.0 : _toDouble(rawCropTop))
        .clamp(0.0, 1.0 - cropHeight)
        .toDouble();
    return SimulationCamera(
      id: json['id'] as String,
      name: json['name'] as String,
      location: json['location'] as String,
      videoAsset: json['videoAsset'] as String,
      fps: _toDouble(json['fps']),
      durationMs: (json['durationMs'] as num).toInt(),
      width: (json['width'] as num).toInt(),
      height: (json['height'] as num).toInt(),
      roi: roi,
      samples: samples,
      events: events,
      displayCropTop: cropTop,
      displayCropHeight: cropHeight,
    );
  }

  static SimulationSample _sampleFromJson(Map<String, dynamic> json) {
    final boxes = (json['boxes'] as List<dynamic>? ?? const [])
        .map((item) => _boxFromJson(item as Map<String, dynamic>))
        .toList();
    return SimulationSample(tMs: (json['tMs'] as num).toInt(), boxes: boxes);
  }

  static SimulationEvent _eventFromJson(Map<String, dynamic> json) {
    final className = json['className'] as String? ?? 'unknown';
    final boxPayload = json['box'] as Map<String, dynamic>? ?? const {};
    final box = _boxFromJson(boxPayload);
    return SimulationEvent(
      id: json['id'] as String,
      cameraId: json['cameraId'] as String,
      className: className,
      vehicleType: _vehicleTypeFrom(className),
      confidence: _toDouble(json['confidence']),
      startMs: (json['startMs'] as num?)?.toInt() ?? 0,
      endMs: (json['endMs'] as num?)?.toInt() ?? 0,
      box: SimulationBox(
        className: className,
        vehicleType: box.vehicleType,
        confidence: _toDouble(json['confidence']),
        x: box.x,
        y: box.y,
        width: box.width,
        height: box.height,
        inRoi: true,
        violation: true,
        eventId: json['id'] as String,
      ),
      snapshotAsset: json['snapshotAsset'] as String? ?? '',
    );
  }

  static SimulationBox _boxFromJson(Map<String, dynamic> json) {
    final className = json['className'] as String? ?? 'unknown';
    return SimulationBox(
      className: className,
      vehicleType: _vehicleTypeFrom(className),
      confidence: _toDouble(json['confidence']),
      x: _toDouble(json['x']),
      y: _toDouble(json['y']),
      width: _toDouble(json['w']),
      height: _toDouble(json['h']),
      inRoi: json['inRoi'] as bool? ?? false,
      violation: json['violation'] as bool? ?? false,
      eventId: json['eventId'] as String?,
    );
  }

  static VehicleType _vehicleTypeFrom(String className) => switch (className) {
    'bicycle' || 'motorcycle' => VehicleType.motorcycle,
    'car' || 'truck' || 'bus' => VehicleType.car,
    _ => VehicleType.unknown,
  };

  static double _toDouble(Object? value) => switch (value) {
    num number => number.toDouble(),
    String text => double.tryParse(text) ?? 0.0,
    _ => 0.0,
  };
}
