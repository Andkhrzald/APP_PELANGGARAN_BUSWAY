import 'package:flutter/foundation.dart';

import '../models/camera_status_model.dart';
import '../models/simulation_model.dart';
import '../services/monitoring_service.dart';
import '../services/service_exception.dart';

class MonitoringProvider extends ChangeNotifier {
  MonitoringProvider(this._service);

  final MonitoringService _service;

  List<CameraStatusModel> _cameras = [];
  SimulationCamera? _selectedFeed;
  String? _selectedCameraId;
  bool _isLoading = false;
  String? _error;

  List<CameraStatusModel> get cameras => List.unmodifiable(_cameras);
  SimulationCamera? get selectedFeed => _selectedFeed;
  String? get selectedCameraId => _selectedCameraId;
  bool get isLoading => _isLoading;
  String? get error => _error;

  CameraStatusModel? get selectedCamera {
    if (_selectedCameraId == null) return null;
    return _cameras.where((item) => item.id == _selectedCameraId).firstOrNull;
  }

  Future<void> start() async {
    if (_cameras.isNotEmpty) return;
    await _loadCameras();
  }

  void stop() {}

  Future<void> _loadCameras() async {
    _isLoading = true;
    notifyListeners();
    try {
      _cameras = await _service.fetchCameras();
      _selectedCameraId ??= _cameras.firstOrNull?.id;
      _syncFeed();
      _error = null;
    } on ServiceException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Gagal memuat data simulasi kamera.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();
    try {
      _cameras = await _service.fetchCameras();
      _syncFeed();
      _error = null;
    } on ServiceException catch (error) {
      _error = error.message;
    } catch (_) {
      _error = 'Gagal memuat data simulasi kamera.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectCamera(String id) async {
    if (_selectedCameraId == id) return;
    _selectedCameraId = id;
    _syncFeed();
    notifyListeners();
  }

  void _syncFeed() {
    final id = _selectedCameraId;
    _selectedFeed = id == null ? null : _service.camera(id);
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
