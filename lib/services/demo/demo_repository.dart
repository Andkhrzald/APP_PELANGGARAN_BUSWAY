import 'dart:convert';

import 'package:flutter/services.dart';

import '../../models/simulation_model.dart';

class DemoRepository {
  static const assetPath = 'assets/demo/simulation_data.json';

  Future<SimulationDataset> load() async {
    final raw = await rootBundle.loadString(assetPath);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return SimulationDataset.fromJson(json);
  }
}
