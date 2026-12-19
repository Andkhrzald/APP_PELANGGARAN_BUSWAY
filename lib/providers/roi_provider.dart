import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/simulation_model.dart';

class RoiProvider extends ChangeNotifier {
  static const storageKey = 'roi_overrides_v1';

  final Map<String, List<SimulationPoint>> _overrides = {};
  bool _loaded = false;

  bool get loaded => _loaded;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      _overrides
        ..clear()
        ..addAll(raw == null ? const {} : _decode(raw));
    } catch (_) {
      _overrides.clear();
    }
    _loaded = true;
    notifyListeners();
  }

  List<SimulationPoint> roiFor(SimulationCamera camera) =>
      List.unmodifiable(_overrides[camera.id] ?? camera.roi);

  bool isCustomized(String cameraId) => _overrides.containsKey(cameraId);

  Future<void> saveRoi(String cameraId, List<SimulationPoint> roi) async {
    final normalized = roi
        .map(
          (point) => SimulationPoint(
            point.x.clamp(0.0, 1.0).toDouble(),
            point.y.clamp(0.0, 1.0).toDouble(),
          ),
        )
        .toList(growable: false);
    if (!isValidRoi(normalized)) {
      throw ArgumentError('ROI tidak valid.');
    }
    final next = Map<String, List<SimulationPoint>>.from(_overrides)
      ..[cameraId] = normalized;
    await _write(next);
    _overrides
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  Future<void> resetRoi(String cameraId) async {
    if (!_overrides.containsKey(cameraId)) return;
    final next = Map<String, List<SimulationPoint>>.from(_overrides)
      ..remove(cameraId);
    await _write(next);
    _overrides
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  Future<void> _write(Map<String, List<SimulationPoint>> overrides) async {
    final prefs = await SharedPreferences.getInstance();
    if (overrides.isEmpty) {
      await prefs.remove(storageKey);
      return;
    }
    final payload = overrides.map(
      (cameraId, points) => MapEntry(
        cameraId,
        points
            .map(
              (point) => [
                double.parse(point.x.toStringAsFixed(6)),
                double.parse(point.y.toStringAsFixed(6)),
              ],
            )
            .toList(growable: false),
      ),
    );
    await prefs.setString(storageKey, jsonEncode(payload));
  }

  static Map<String, List<SimulationPoint>> _decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};
    final result = <String, List<SimulationPoint>>{};
    for (final entry in decoded.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is! String || value is! List) continue;
      final points = <SimulationPoint>[];
      for (final item in value) {
        if (item is! List || item.length < 2) continue;
        final x = item[0];
        final y = item[1];
        if (x is! num || y is! num) continue;
        points.add(SimulationPoint(x.toDouble(), y.toDouble()));
      }
      if (isValidRoi(points)) {
        result[key] = List.unmodifiable(points);
      }
    }
    return result;
  }
}
