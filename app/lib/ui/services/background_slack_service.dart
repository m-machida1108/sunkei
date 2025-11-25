import 'dart:io';
import 'package:flutter/services.dart';

/// Service for scheduling background Slack notifications on Android.
/// 
/// This service uses platform-specific code to schedule Slack webhook calls
/// that will be executed even when the app is in the background or terminated.
/// 
/// Note: This feature is only available on Android. iOS will return false.
class BackgroundSlackService {
  static const _channel = MethodChannel('com.example.sunkei/background_slack');
  
  /// Check if the device can schedule exact alarms.
  /// 
  /// On Android 12+, this requires the SCHEDULE_EXACT_ALARM permission.
  /// Returns true on older Android versions or if permission is granted.
  /// Returns false on iOS (not supported).
  static Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) {
      return false;
    }
    
    try {
      final result = await _channel.invokeMethod('canScheduleExactAlarms');
      return result == true;
    } catch (e) {
      print('Error checking exact alarm permission: $e');
      return false;
    }
  }
  
  /// Schedule a background Slack notification.
  /// 
  /// [scheduledTime]: The exact time when the Slack webhook should be called
  /// [webhookUrl]: The Slack webhook URL to POST the message to
  /// [message]: The message content to send to Slack
  /// [notificationId]: Unique ID for this notification (used for cancellation)
  /// 
  /// Returns true if scheduling was successful, false otherwise.
  /// 
  /// Note: On Android 12+, if SCHEDULE_EXACT_ALARM permission is not granted,
  /// the alarm may be inexact (delayed by a few minutes).
  /// 
  /// iOS: Always returns false (not supported).
  static Future<bool> scheduleSlackNotification({
    required DateTime scheduledTime,
    required String webhookUrl,
    required String message,
    required int notificationId,
  }) async {
    if (!Platform.isAndroid) {
      print('Background Slack notifications are only supported on Android');
      return false;
    }
    
    try {
      final result = await _channel.invokeMethod('scheduleSlackNotification', {
        'scheduled_time_ms': scheduledTime.millisecondsSinceEpoch,
        'webhook_url': webhookUrl,
        'message': message,
        'notification_id': notificationId,
      });
      return result == true;
    } catch (e) {
      print('Error scheduling background Slack notification: $e');
      return false;
    }
  }
  
  /// Cancel a previously scheduled Slack notification.
  /// 
  /// [notificationId]: The ID of the notification to cancel
  /// 
  /// Returns true if cancellation was successful, false otherwise.
  static Future<bool> cancelSlackNotification(int notificationId) async {
    if (!Platform.isAndroid) {
      return false;
    }
    
    try {
      final result = await _channel.invokeMethod('cancelSlackNotification', {
        'notification_id': notificationId,
      });
      return result == true;
    } catch (e) {
      print('Error canceling background Slack notification: $e');
      return false;
    }
  }
}
