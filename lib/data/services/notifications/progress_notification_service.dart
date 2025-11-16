import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hidroly/data/services/notifications/notification_service.dart';
import 'package:hidroly/domain/models/water_button.dart';
import 'package:logger/logger.dart';

class ProgressNotificationService {
  static const MethodChannel _channel = MethodChannel('com.om1cael.hidroly/notification_actions');
  final NotificationService _notificationService = NotificationService();
  final Logger _logger = Logger();
  
  // Callback to handle water addition from notification actions
  Function(int)? onAddWaterFromNotification;

  ProgressNotificationService() {
    _setupMethodChannelHandler();
  }

  void _setupMethodChannelHandler() {
    _channel.setMethodCallHandler((call) async {
      _logger.i('Method channel received: ${call.method}');
      if (call.method == 'addWater') {
        final int amount = call.arguments as int;
        _logger.i('Adding water from notification: $amount ml');
        if (onAddWaterFromNotification != null) {
          await onAddWaterFromNotification!(amount);
        }
      }
    });
  }

  Future<void> showOrUpdateProgressNotification({
    required BuildContext context,
    required int currentAmount,
    required int dailyGoal,
    required List<WaterButton> customCups,
    required bool isMetric,
  }) async {
    // Get the first 3 custom cups for quick actions
    final sortedCups = List<WaterButton>.from(customCups);
    sortedCups.sort((a, b) => (a.position ?? 0).compareTo(b.position ?? 0));
    
    final quickAddAmounts = sortedCups.take(3).map((cup) => cup.amount).toList();
    
    // Ensure we have at least 3 amounts (use defaults if needed)
    while (quickAddAmounts.length < 3) {
      final defaultAmount = isMetric ? 250 : 237; // 250ml or 8 fl oz (237ml)
      quickAddAmounts.add(defaultAmount);
    }

    await _notificationService.showProgressNotification(
      context,
      currentAmount,
      dailyGoal,
      quickAddAmounts,
      isMetric,
    );
  }

  Future<void> cancelProgressNotification() async {
    await _notificationService.cancelProgressNotification();
  }
}
