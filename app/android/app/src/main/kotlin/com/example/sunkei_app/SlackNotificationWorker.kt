package com.example.sunkei_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.work.Worker
import androidx.work.WorkerParameters
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.util.concurrent.TimeUnit

/**
 * Worker for sending Slack notifications in the background.
 * Uses OkHttp to make HTTP POST requests to Slack Webhook URLs.
 */
class SlackNotificationWorker(
    private val context: Context,
    params: WorkerParameters
) : Worker(context, params) {
    
    private val client = OkHttpClient.Builder()
        .connectTimeout(10, TimeUnit.SECONDS)
        .writeTimeout(10, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .build()
    
    override fun doWork(): Result {
        val webhookUrl = inputData.getString(KEY_WEBHOOK_URL)
        val message = inputData.getString(KEY_MESSAGE)
        val notificationId = inputData.getInt(KEY_NOTIFICATION_ID, 0)
        
        if (webhookUrl == null || message == null) {
            Log.e(TAG, "Missing required input data")
            return Result.failure()
        }
        
        // Check if this notification was already handled in foreground
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val storedIdForTimer = prefs.getInt("flutter.sunkei_notification_id", -1)
        val storedIdForSequence = prefs.getInt("flutter.sunkei_sequence_notification_id", -1)
        
        if (storedIdForTimer != notificationId && storedIdForSequence != notificationId) {
            Log.d(TAG, "Notification ID $notificationId not found in SharedPreferences, skipping (already handled in foreground)")
            return Result.success()
        }
        
        Log.d(TAG, "Attempting to send Slack notification (ID: $notificationId)")
        
        return try {
            val success = sendSlackNotification(webhookUrl, message)
            if (success) {
                Log.d(TAG, "Slack notification sent successfully")
                showSuccessNotification(notificationId, message)
                Result.success()
            } else {
                Log.w(TAG, "Slack notification failed, will retry")
                showErrorNotification(notificationId, "Slack送信失敗、リトライします")
                Result.retry()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error sending Slack notification", e)
            showErrorNotification(notificationId, "Slack送信エラー: ${e.message}")
            Result.retry()
        }
    }
    
    private fun sendSlackNotification(webhookUrl: String, message: String): Boolean {
        val json = JSONObject().apply {
            put("text", message)
        }
        
        val body = json.toString()
            .toRequestBody("application/json; charset=utf-8".toMediaType())
        
        val request = Request.Builder()
            .url(webhookUrl)
            .post(body)
            .build()
        
        return try {
            client.newCall(request).execute().use { response ->
                val success = response.isSuccessful
                if (!success) {
                    Log.w(TAG, "Slack API returned error: ${response.code} ${response.message}")
                }
                success
            }
        } catch (e: Exception) {
            Log.e(TAG, "HTTP request failed", e)
            false
        }
    }
    
    private fun showSuccessNotification(id: Int, message: String) {
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        
        // Create notification channel for Android O+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Timer Notifications",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Notifications for timer completion"
            }
            notificationManager.createNotificationChannel(channel)
        }
        
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle("タイマー終了")
            .setContentText(message)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setAutoCancel(true)
            .build()
        
        notificationManager.notify(id, notification)
    }
    
    private fun showErrorNotification(id: Int, errorMessage: String) {
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        
        // Create notification channel for Android O+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Timer Notifications",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Notifications for timer completion"
            }
            notificationManager.createNotificationChannel(channel)
        }
        
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .setContentTitle("通知エラー")
            .setContentText(errorMessage)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setAutoCancel(true)
            .build()
        
        notificationManager.notify(id + 10000, notification) // Different ID to avoid collision
    }
    
    companion object {
        private const val TAG = "SlackNotificationWork"
        private const val CHANNEL_ID = "timer_notifications"
        
        const val KEY_WEBHOOK_URL = "webhook_url"
        const val KEY_MESSAGE = "message"
        const val KEY_NOTIFICATION_ID = "notification_id"
    }
}
