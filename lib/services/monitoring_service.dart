import '../models/camera_status_model.dart';
import '../models/simulation_model.dart';

abstract class MonitoringService {
  Future<List<CameraStatusModel>> fetchCameras();

  SimulationCamera? camera(String id);
}
