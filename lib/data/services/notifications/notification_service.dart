import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hidroly/domain/models/enum/settings.dart';
import 'package:hidroly/l10n/app_localizations.dart';
import 'package:hidroly/utils/app_date_utils.dart';
import 'package:workmanager/workmanager.dart';

class NotificationService {
  final flutterLocalNotificationsPlugin 
    = FlutterLocalNotificationsPlugin();

  static const String progressChannelId = 'water-progress';
  static const String reminderChannelId = 'water-reminder';
  static const int progressNotificationId = 1;

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      "@mipmap/ic_launcher"
    );

    final InitializationSettings initializationSettings = 
      InitializationSettings(
        android: androidSettings,
      );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
  }

  @pragma('vm:entry-point')
  static void notificationTapBackground(NotificationResponse response) {
    // Handle background notification tap
    // This is called when the app is not in foreground
  }

  void _onNotificationResponse(NotificationResponse response) {
    // Handle notification action responses
    if (response.actionId != null && response.actionId!.startsWith('add_')) {
      // Extract the amount from the action ID
      final amountStr = response.actionId!.substring(4);
      final amount = int.tryParse(amountStr);
      
      if (amount != null && onNotificationAction != null) {
        onNotificationAction!(amount);
      }
    }
  }

  // Callback for notification actions
  Function(int)? onNotificationAction;
  
  Future<void> showNotification(
    String notificationTitle,
    String notificationBody,
  ) async {
    final androidNotificationDetails = AndroidNotificationDetails(
      reminderChannelId, 
      'Remind me to drink water',
      channelDescription: 'Get reminders to drink water throughout the day',
      importance: Importance.max,
      priority: Priority.high,
    );

    final notificationDetails = NotificationDetails(
      android: androidNotificationDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      0, 
      notificationTitle, 
      notificationBody, 
      notificationDetails
    );
  }

  Future<void> showProgressNotification(
    BuildContext context,
    int currentAmount,
    int dailyGoal,
    List<int> quickAddAmounts,
    bool isMetric,
  ) async {
    if (quickAddAmounts.length < 3) {
      throw ArgumentError('quickAddAmounts must contain at least 3 values');
    }

    final progress = dailyGoal > 0 ? (currentAmount * 100) ~/ dailyGoal : 0;
    final cappedProgress = progress > 100 ? 100 : progress;

    // Get localized strings
    final localizations = AppLocalizations.of(context);
    final progressText = localizations?.progressCircleOf ?? 'of';
    
    // Format the amounts based on unit system
    final unit = isMetric ? 'ml' : 'fl oz';
    String formatAmount(int amount) {
      if (isMetric) {
        return '$amount';
      } else {
        // Convert ml to fl oz
        final flOz = (amount / 29.5735).round();
        return '$flOz';
      }
    }

    final androidNotificationDetails = AndroidNotificationDetails(
      progressChannelId,
      'Water Progress',
      channelDescription: 'Shows your daily water intake progress',
      importance: Importance.low,
      priority: Priority.low,
      onlyAlertOnce: true,
      ongoing: true,
      showProgress: true,
      maxProgress: 100,
      progress: cappedProgress,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'add_${quickAddAmounts[0]}',
          '+${formatAmount(quickAddAmounts[0])} $unit',
          showsUserInterface: true,
          contextual: false,
        ),
        AndroidNotificationAction(
          'add_${quickAddAmounts[1]}',
          '+${formatAmount(quickAddAmounts[1])} $unit',
          showsUserInterface: true,
          contextual: false,
        ),
        AndroidNotificationAction(
          'add_${quickAddAmounts[2]}',
          '+${formatAmount(quickAddAmounts[2])} $unit',
          showsUserInterface: true,
          contextual: false,
        ),
      ],
    );

    final notificationDetails = NotificationDetails(
      android: androidNotificationDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      progressNotificationId,
      '💧 ${formatAmount(currentAmount)} $progressText ${formatAmount(dailyGoal)} $unit',
      '$cappedProgress% ${localizations?.progressNotificationCompleted ?? "completed"}',
      notificationDetails,
      payload: 'progress_notification',
    );
  }

  Future<void> cancelProgressNotification() async {
    await flutterLocalNotificationsPlugin.cancel(progressNotificationId);
  }

  Future<bool> registerPeriodicNotificationTask(
    BuildContext context, 
    TimeOfDay wakeUpTime,
    TimeOfDay sleepTime,
    {int frequencyInMinutes = 120}
  ) async {
    final workManager = Workmanager();

    final formattedWakeUpTime = AppDateUtils.formatTime(
      wakeUpTime.hour, 
      wakeUpTime.minute
    );

    final formattedSleepTime = AppDateUtils.formatTime(
      sleepTime.hour,
      sleepTime.minute
    );
    
    await workManager.cancelAll();
    
    if(!context.mounted) return false;
    await workManager.registerPeriodicTask(
      'notification',
      'notificationTask',
      frequency: Duration(minutes: frequencyInMinutes),
      inputData: {
        Settings.wakeUpTime.value: formattedWakeUpTime,
        Settings.sleepTime.value: formattedSleepTime,
        'title': AppLocalizations.of(context)!.reminderNotificationTitle,
        'body': AppLocalizations.of(context)!.reminderNotificationBody,
      }
    );

    return true;
  }
}