import '../../models/camera_status_model.dart';
import '../../models/simulation_model.dart';
import '../monitoring_service.dart';

class MockMonitoringService implements MonitoringService {
  MockMonitoringService(this._dataset);

  final SimulationDataset _dataset;

  @override
  Future<List<CameraStatusModel>> fetchCameras() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return _dataset.cameraStatuses(DateTime.now());
  }

  @override
  SimulationCamera? camera(String id) => _dataset.cameraById(id);
}
