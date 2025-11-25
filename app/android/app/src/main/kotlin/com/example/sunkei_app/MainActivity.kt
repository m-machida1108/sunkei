package com.example.sunkei_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.sunkei/background_slack"
    private val TAG = "MainActivity"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleSlackNotification" -> {
                        val scheduledTimeMs = call.argument<Long>("scheduled_time_ms")
                        val webhookUrl = call.argument<String>("webhook_url")
                        val message = call.argument<String>("message")
                        val notificationId = call.argument<Int>("notification_id")
                        
                        if (scheduledTimeMs != null && webhookUrl != null && 
                            message != null && notificationId != null) {
                            try {
                                scheduleSlackNotification(
                                    scheduledTimeMs, 
                                    webhookUrl, 
                                    message, 
                                    notificationId
                                )
                                result.success(true)
                            } catch (e: Exception) {
                                Log.e(TAG, "Error scheduling Slack notification", e)
                                result.error("SCHEDULE_ERROR", e.message, null)
                            }
                        } else {
                            result.error("INVALID_ARGS", "Missing required arguments", null)
                        }
                    }
                    "cancelSlackNotification" -> {
                        val notificationId = call.argument<Int>("notification_id")
                        if (notificationId != null) {
                            try {
                                cancelSlackNotification(notificationId)
                                result.success(true)
                            } catch (e: Exception) {
                                Log.e(TAG, "Error canceling Slack notification", e)
                                result.error("CANCEL_ERROR", e.message, null)
                            }
                        } else {
                            result.error("INVALID_ARGS", "Missing notification_id", null)
                        }
                    }
                    "canScheduleExactAlarms" -> {
                        val canSchedule = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                            alarmManager.canScheduleExactAlarms()
                        } else {
                            true // Always allowed on older Android versions
                        }
                        result.success(canSchedule)
                    }
                    else -> result.notImplemented()
                }
            }
    }
    
    private fun scheduleSlackNotification(
        scheduledTimeMs: Long,
        webhookUrl: String,
        message: String,
        notificationId: Int
    ) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        
        val intent = Intent(this, SlackNotificationReceiver::class.java).apply {
            action = "com.example.sunkei.SLACK_NOTIFICATION"
            putExtra(SlackNotificationReceiver.EXTRA_WEBHOOK_URL, webhookUrl)
            putExtra(SlackNotificationReceiver.EXTRA_MESSAGE, message)
            putExtra(SlackNotificationReceiver.EXTRA_NOTIFICATION_ID, notificationId)
        }
        
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            notificationId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        Log.d(TAG, "Scheduling alarm for notification ID: $notificationId at time: $scheduledTimeMs")
        
        // Schedule exact alarm based on Android version and permissions
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    scheduledTimeMs,
                    pendingIntent
                )
                Log.d(TAG, "Scheduled exact alarm (Android 12+)")
            } else {
                // Fallback to inexact alarm if permission not granted
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    scheduledTimeMs,
                    pendingIntent
                )
                Log.w(TAG, "Scheduled inexact alarm (no SCHEDULE_EXACT_ALARM permission)")
            }
        } else {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                scheduledTimeMs,
                pendingIntent
            )
            Log.d(TAG, "Scheduled exact alarm (Android < 12)")
        }
    }
    
    private fun cancelSlackNotification(notificationId: Int) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, SlackNotificationReceiver::class.java).apply {
            action = "com.example.sunkei.SLACK_NOTIFICATION"
        }
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            notificationId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
        Log.d(TAG, "Canceled alarm for notification ID: $notificationId")
    }
}
