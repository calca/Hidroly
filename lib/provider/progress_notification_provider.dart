import 'package:flutter/material.dart';
import 'package:hidroly/data/services/notifications/progress_notification_service.dart';
import 'package:hidroly/domain/models/water_button.dart';
import 'package:logger/logger.dart';

class ProgressNotificationProvider extends ChangeNotifier {
  final ProgressNotificationService _service = ProgressNotificationService();
  final Logger _logger = Logger();
  bool _isEnabled = false;

  bool get isEnabled => _isEnabled;

  set isEnabled(bool value) {
    _isEnabled = value;
    notifyListeners();
  }

  ProgressNotificationProvider() {
    // Set up callback to handle water additions from notification
    _service.onAddWaterFromNotification = (amount) async {
      _logger.i('Progress notification provider received water addition: $amount ml');
      // This callback will be set by the DayProvider
      if (onAddWater != null) {
        await onAddWater!(amount);
      }
    };
  }

  // Callback to be set by DayProvider to handle water additions
  Future<void> Function(int)? onAddWater;

  Future<void> showOrUpdateNotification({
    required BuildContext context,
    required int currentAmount,
    required int dailyGoal,
    required List<WaterButton> customCups,
    required bool isMetric,
  }) async {
    if (!_isEnabled) return;

    try {
      await _service.showOrUpdateProgressNotification(
        context: context,
        currentAmount: currentAmount,
        dailyGoal: dailyGoal,
        customCups: customCups,
        isMetric: isMetric,
      );
    } catch (e) {
      _logger.e('Error showing progress notification: $e');
    }
  }

  Future<void> cancelNotification() async {
    try {
      await _service.cancelProgressNotification();
    } catch (e) {
      _logger.e('Error canceling progress notification: $e');
    }
  }

  Future<void> enableProgressNotification() async {
    _isEnabled = true;
    notifyListeners();
  }

  Future<void> disableProgressNotification() async {
    _isEnabled = false;
    await cancelNotification();
    notifyListeners();
  }
}
