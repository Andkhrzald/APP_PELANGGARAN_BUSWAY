import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_strings.dart';
import 'core/routes/app_router.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'models/simulation_model.dart';
import 'providers/app_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/monitoring_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/preferences_provider.dart';
import 'providers/roi_provider.dart';
import 'providers/statistics_provider.dart';
import 'providers/violation_provider.dart';
import 'services/mock/mock_auth_service.dart';
import 'services/mock/mock_monitoring_service.dart';
import 'services/mock/mock_notification_service.dart';
import 'services/mock/mock_statistics_service.dart';
import 'services/mock/mock_violation_service.dart';

class EtleApp extends StatefulWidget {
  const EtleApp({super.key, this.demoData});

  final SimulationDataset? demoData;

  @override
  State<EtleApp> createState() => _EtleAppState();
}

class _EtleAppState extends State<EtleApp> {
  late final _authService = MockAuthService();
  late final MockNotificationService _notificationService;
  late final MockViolationService _violationService;
  late final MockStatisticsService _statisticsService;
  late final MockMonitoringService _monitoringService;

  @override
  void initState() {
    super.initState();
    final dataset = widget.demoData ?? SimulationDataset.empty;
    _notificationService = MockNotificationService(
      violationCount: dataset.events.length,
    );
    _violationService = MockViolationService(dataset);
    _statisticsService = MockStatisticsService(_violationService);
    _monitoringService = MockMonitoringService(dataset);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider(_authService)),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(_statisticsService),
        ),
        ChangeNotifierProvider(
          create: (_) => ViolationProvider(_violationService),
        ),
        ChangeNotifierProvider(
          create: (_) => MonitoringProvider(_monitoringService),
        ),
        ChangeNotifierProvider(
          create: (_) => StatisticsProvider(_statisticsService),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationProvider(_notificationService),
        ),
        ChangeNotifierProvider(create: (_) => PreferencesProvider()..load()),
        ChangeNotifierProvider(create: (_) => RoiProvider()..load()),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
