import 'package:flutter/material.dart';
import 'package:hidroly/config/providers.dart';
import 'package:hidroly/l10n/app_localizations.dart';
import 'package:hidroly/pages/home_page.dart';
import 'package:hidroly/provider/custom_cups_provider.dart';
import 'package:hidroly/provider/day_provider.dart';
import 'package:hidroly/provider/progress_notification_provider.dart';
import 'package:hidroly/provider/settings_provider.dart';
import 'package:hidroly/data/services/notifications/notification_service.dart';
import 'package:hidroly/data/services/notifications/notification_task_service.dart';
import 'package:hidroly/ui/core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if(task == 'notificationTask') {
      if(inputData == null) {
        return Future.value(false);
      }

      await NotificationTaskService.executeNotificationTask(inputData);
    }
  
    return Future.value(true);
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notificationService = NotificationService();
  await notificationService.initialize();
  await Workmanager().initialize(
    callbackDispatcher
  );

  runApp(
    MultiProvider(
      providers: Providers().providers,
      child: MainApp(notificationService: notificationService),
    )
  );
}

class MainApp extends StatefulWidget {
  static ValueNotifier<ThemeMode> themeNotifier =
    ValueNotifier(ThemeMode.system);
  
  final NotificationService notificationService;
  
  const MainApp({super.key, required this.notificationService});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ThemeMode? theme = await context.read<SettingsProvider>().readTheme();
      MainApp.themeNotifier.value = theme;
      
      // Set up notification action callback
      _setupNotificationCallback();
    });
  }

  void _setupNotificationCallback() {
    widget.notificationService.onNotificationAction = (amount) async {
      final dayProvider = context.read<DayProvider>();
      final progressNotificationProvider = context.read<ProgressNotificationProvider>();
      
      await dayProvider.addWater(amount);
      
      // Update the progress notification
      final day = dayProvider.day;
      final customCups = context.read<CustomCupsProvider>().customCups;
      final isMetric = context.read<SettingsProvider>().isMetric;
      
      if (day != null) {
        await progressNotificationProvider.showOrUpdateNotification(
          context: context,
          currentAmount: day.currentAmount,
          dailyGoal: day.dailyGoal,
          customCups: customCups,
          isMetric: isMetric,
        );
      }
    };
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    if(state == AppLifecycleState.resumed) {
      context.read<DayProvider>().createAndLoadIfNewDay();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: MainApp.themeNotifier,
      builder: (_, theme, _) {
        return MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          themeMode: theme,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const HomePage(),
        );
      }
    );
  }
}