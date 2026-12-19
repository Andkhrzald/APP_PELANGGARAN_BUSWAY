import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'models/simulation_model.dart';
import 'services/demo/demo_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    dotenv.loadFromString(envString: '');
  }
  var dataset = SimulationDataset.empty;
  try {
    dataset = await DemoRepository().load();
  } catch (error) {
    debugPrint('Gagal memuat data simulasi: $error');
  }
  runApp(EtleApp(demoData: dataset));
}
