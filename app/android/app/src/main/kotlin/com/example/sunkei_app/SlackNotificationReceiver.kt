package com.example.sunkei_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.work.*
import java.util.concurrent.TimeUnit

/**
 * BroadcastReceiver for handling scheduled Slack notifications.
 * Triggered by AlarmManager at the specified time.
 */
class SlackNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d(TAG, "Received Slack notification intent")
        
        val webhookUrl = intent.getStringExtra(EXTRA_WEBHOOK_URL)
        val message = intent.getStringExtra(EXTRA_MESSAGE)
        val notificationId = intent.getIntExtra(EXTRA_NOTIFICATION_ID, 0)
        
        if (webhookUrl == null || message == null) {
            Log.e(TAG, "Missing required extras: webhookUrl=$webhookUrl, message=$message")
            return
        }
        
        Log.d(TAG, "Scheduling WorkManager task for notification ID: $notificationId")
        
        // Use WorkManager to handle the actual network request
        val workRequest = OneTimeWorkRequestBuilder<SlackNotificationWorker>()
            .setInputData(
                workDataOf(
                    SlackNotificationWorker.KEY_WEBHOOK_URL to webhookUrl,
                    SlackNotificationWorker.KEY_MESSAGE to message,
                    SlackNotificationWorker.KEY_NOTIFICATION_ID to notificationId
                )
            )
            .setConstraints(
                Constraints.Builder()
                    .setRequiredNetworkType(NetworkType.CONNECTED)
                    .build()
            )
            .setBackoffCriteria(
                BackoffPolicy.EXPONENTIAL,
                WorkRequest.MIN_BACKOFF_MILLIS,
                TimeUnit.MILLISECONDS
            )
            .build()
        
        WorkManager.getInstance(context).enqueue(workRequest)
    }
    
    companion object {
        private const val TAG = "SlackNotificationRcv"
        const val EXTRA_WEBHOOK_URL = "webhook_url"
        const val EXTRA_MESSAGE = "message"
        const val EXTRA_NOTIFICATION_ID = "notification_id"
    }
}
