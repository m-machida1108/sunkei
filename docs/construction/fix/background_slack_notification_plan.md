# バックグラウンドSlack通知実装計画書

## 概要
アプリがバックグラウンド状態でも、タイマー終了時に自動的にSlack通知を送信できるようにする。

## 背景
- 現状：ローカル通知は表示されるが、Slack通知はアプリ再開時まで保留される
- 問題：リアルタイムなSlack通知ができず、ユーザー体験が損なわれる
- 解決：ネイティブのバックグラウンド処理を使用してSlack通知を即座に送信

## 技術的課題

### Flutterの制限
- Flutterアプリはバックグラウンドで長時間実行できない
- HTTPリクエスト（Slack API呼び出し）の実行が制限される
- プラットフォーム固有のバックグラウンド処理が必要

### プラットフォーム別の制約

#### Android
- **Android 8.0+**: バックグラウンドサービスの制限が厳しい
- **WorkManager**: 正確なタイミング保証なし（数分の遅延あり）
- **AlarmManager**: 正確なタイミング可能だが、バッテリー最適化の影響を受ける
- **Doze mode**: バッテリー節約モードでタスクが遅延

#### iOS
- **Background Modes**: 限定的なバックグラウンド実行のみ許可
- **Background Fetch**: システムが実行タイミングを制御（不確実）
- **Push Notifications**: サーバー経由が必要
- **Background Tasks**: 正確なタイミング保証なし

---

## 実装アプローチ

### Android実装

#### 使用技術
- **AlarmManager + BroadcastReceiver**
  - 正確なタイミングでバックグラウンドタスクを実行
  - `setExactAndAllowWhileIdle()` メソッドを使用
  - Android 12+ では `SCHEDULE_EXACT_ALARM` パーミッション必要

#### 実装フロー
```
1. タイマー開始時
   └─> AlarmManagerに通知タスクをスケジュール
       └─> 通知データ（Slack URL、メッセージ）をIntent Extraに保存

2. タイマー終了時
   └─> BroadcastReceiverが起動
       └─> WorkManagerでワンタイムタスクを実行
           └─> Slack API呼び出し（HTTP POST）
               ├─> 成功: ローカル通知表示
               └─> 失敗: リトライ設定（最大3回）

3. アプリ再開時
   └─> 未送信の通知を確認・再送信
```

### iOS実装

#### 使用技術
- **UNNotificationServiceExtension**
  - 通知配信時にコードを実行
  - ただし、ローカル通知では制限あり
- **代替案: Silent Push Notification**
  - サーバー経由でプッシュ通知
  - バックグラウンドで処理可能

#### 制約と妥協案
iOSではローカルスケジュールからのバックグラウンド実行が困難なため：
- **妥協案1**: ローカル通知タップ時にSlack送信
- **妥協案2**: サーバーサイドスケジューリングの導入を推奨
- **妥協案3**: iOS版は現状維持（アプリ再開時に送信）

---

## 詳細実装計画

### Phase 1: Android実装（優先）

#### 1.1 パーミッション追加
**ファイル**: `app/android/app/src/main/AndroidManifest.xml`

```xml
<!-- 既存のパーミッション -->
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.WAKE_LOCK" />

<!-- 追加するパーミッション -->
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
<uses-permission android:name="android.permission.USE_EXACT_ALARM" />
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
```

#### 1.2 BroadcastReceiver作成
**ファイル**: `app/android/app/src/main/kotlin/com/example/sunkei/SlackNotificationReceiver.kt`

```kotlin
package com.example.sunkei

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.work.*
import java.util.concurrent.TimeUnit

class SlackNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val webhookUrl = intent.getStringExtra("webhook_url") ?: return
        val message = intent.getStringExtra("message") ?: return
        val notificationId = intent.getIntExtra("notification_id", 0)
        
        // WorkManagerでSlack通知を送信
        val workRequest = OneTimeWorkRequestBuilder<SlackNotificationWorker>()
            .setInputData(
                workDataOf(
                    "webhook_url" to webhookUrl,
                    "message" to message,
                    "notification_id" to notificationId
                )
            )
            .setBackoffCriteria(
                BackoffPolicy.EXPONENTIAL,
                WorkRequest.MIN_BACKOFF_MILLIS,
                TimeUnit.MILLISECONDS
            )
            .build()
        
        WorkManager.getInstance(context).enqueue(workRequest)
    }
}
```

#### 1.3 Workerクラス作成
**ファイル**: `app/android/app/src/main/kotlin/com/example/sunkei/SlackNotificationWorker.kt`

```kotlin
package com.example.sunkei

import android.content.Context
import android.util.Log
import androidx.work.Worker
import androidx.work.WorkerParameters
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.util.concurrent.TimeUnit

class SlackNotificationWorker(
    context: Context,
    params: WorkerParameters
) : Worker(context, params) {
    
    private val client = OkHttpClient.Builder()
        .connectTimeout(10, TimeUnit.SECONDS)
        .writeTimeout(10, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .build()
    
    override fun doWork(): Result {
        val webhookUrl = inputData.getString("webhook_url") ?: return Result.failure()
        val message = inputData.getString("message") ?: return Result.failure()
        val notificationId = inputData.getInt("notification_id", 0)
        
        return try {
            val success = sendSlackNotification(webhookUrl, message)
            if (success) {
                Log.d("SlackWorker", "Slack notification sent successfully")
                showLocalNotification(notificationId, message)
                Result.success()
            } else {
                Log.w("SlackWorker", "Slack notification failed, will retry")
                Result.retry()
            }
        } catch (e: Exception) {
            Log.e("SlackWorker", "Error sending Slack notification", e)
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
                response.isSuccessful
            }
        } catch (e: Exception) {
            Log.e("SlackWorker", "HTTP request failed", e)
            false
        }
    }
    
    private fun showLocalNotification(id: Int, message: String) {
        // ローカル通知を表示してユーザーに完了を知らせる
        // NotificationManagerを使用
        // 実装は既存のNotificationServiceを参考
    }
}
```

#### 1.4 ManifestにReceiverを登録
**ファイル**: `app/android/app/src/main/AndroidManifest.xml`

```xml
<application>
    <!-- 既存の設定 -->
    
    <!-- 追加: BroadcastReceiver -->
    <receiver 
        android:name=".SlackNotificationReceiver"
        android:enabled="true"
        android:exported="false">
        <intent-filter>
            <action android:name="com.example.sunkei.SLACK_NOTIFICATION" />
        </intent-filter>
    </receiver>
    
    <!-- Boot時に再スケジュール用 (オプション) -->
    <receiver 
        android:name=".BootReceiver"
        android:enabled="true"
        android:exported="false">
        <intent-filter>
            <action android:name="android.intent.action.BOOT_COMPLETED" />
        </intent-filter>
    </receiver>
</application>
```

#### 1.5 build.gradle依存関係追加
**ファイル**: `app/android/app/build.gradle.kts`

```kotlin
dependencies {
    // 既存の依存関係
    
    // 追加: WorkManager
    implementation("androidx.work:work-runtime-ktx:2.9.0")
    
    // 追加: OkHttp (HTTP通信用)
    implementation("com.squareup.okhttp3:okhttp:4.12.0")
}
```

#### 1.6 Flutter側メソッドチャネル実装
**ファイル**: `app/android/app/src/main/kotlin/com/example/sunkei/MainActivity.kt`

```kotlin
package com.example.sunkei

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.sunkei/background_slack"
    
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
                            scheduleSlackNotification(
                                scheduledTimeMs, 
                                webhookUrl, 
                                message, 
                                notificationId
                            )
                            result.success(true)
                        } else {
                            result.error("INVALID_ARGS", "Missing required arguments", null)
                        }
                    }
                    "cancelSlackNotification" -> {
                        val notificationId = call.argument<Int>("notification_id")
                        if (notificationId != null) {
                            cancelSlackNotification(notificationId)
                            result.success(true)
                        } else {
                            result.error("INVALID_ARGS", "Missing notification_id", null)
                        }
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
            putExtra("webhook_url", webhookUrl)
            putExtra("message", message)
            putExtra("notification_id", notificationId)
        }
        
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            notificationId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Android 12+ では正確なアラームのパーミッションチェック
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    scheduledTimeMs,
                    pendingIntent
                )
            } else {
                // パーミッションがない場合は通常のアラーム
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    scheduledTimeMs,
                    pendingIntent
                )
            }
        } else {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                scheduledTimeMs,
                pendingIntent
            )
        }
    }
    
    private fun cancelSlackNotification(notificationId: Int) {
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(this, SlackNotificationReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            notificationId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
    }
}
```

#### 1.7 Flutter側サービスクラス作成
**ファイル**: `app/lib/ui/services/background_slack_service.dart`

```dart
import 'package:flutter/services.dart';

class BackgroundSlackService {
  static const _channel = MethodChannel('com.example.sunkei/background_slack');
  
  /// バックグラウンドでSlack通知をスケジュール
  /// 
  /// [scheduledTime]: 通知送信時刻
  /// [webhookUrl]: Slack Webhook URL
  /// [message]: 送信するメッセージ
  /// [notificationId]: 通知ID（キャンセル時に使用）
  static Future<bool> scheduleSlackNotification({
    required DateTime scheduledTime,
    required String webhookUrl,
    required String message,
    required int notificationId,
  }) async {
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
  
  /// スケジュール済みのSlack通知をキャンセル
  static Future<bool> cancelSlackNotification(int notificationId) async {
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
```

#### 1.8 既存画面への統合
**ファイル**: `app/lib/ui/screens/run_timer_screen.dart`, `sequence_runner_screen.dart`

```dart
// インポート追加
import '../services/background_slack_service.dart';

// _scheduleForBackground() メソッドを修正
Future<void> _scheduleForBackground() async {
  if (_remainingSeconds <= 0) return;
  
  final endTime = DateTime.now().add(Duration(seconds: _remainingSeconds));
  
  // 既存のローカル通知スケジュール
  final notifId = DateTime.now().millisecondsSinceEpoch % 100000;
  await NotificationService.instance.scheduleNotification(
    id: notifId,
    title: 'タイマー終了',
    body: widget.label ?? 'タイマーが終了しました',
    scheduledDate: endTime,
  );
  
  // 新規: バックグラウンドSlack通知スケジュール
  final adapter = ref.read(domainAdapterProvider);
  final webhook = await adapter.loadSlackWebhook('default');
  
  if (webhook != null) {
    final template = _resolveTemplateById(widget.messageTemplateId);
    final message = template?.render({
      'label': widget.label ?? 'タイマー',
      'duration': widget.durationMinutes,
    }) ?? '${widget.label ?? "タイマー"}が終了しました';
    
    await BackgroundSlackService.scheduleSlackNotification(
      scheduledTime: endTime,
      webhookUrl: webhook.url,
      message: message,
      notificationId: notifId,
    );
  }
  
  // SharedPreferencesに保存（既存の実装）
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt('sunkei_running_end', endTime.millisecondsSinceEpoch);
  await prefs.setInt('sunkei_notification_id', notifId);
}
```

### Phase 2: iOS実装（オプション）

#### 制約事項
- iOSではローカルスケジュールからのバックグラウンドHTTPリクエストは実質不可能
- UNNotificationServiceExtensionは**リモート通知**でのみ動作
- ローカル通知では拡張機能が実行されない

#### 推奨アプローチ
1. **iOS版は現状維持**: アプリ再開時にSlack送信
2. **将来的な改善**: プッシュ通知サーバーの導入を検討
3. **ユーザー通知**: iOS版では制限があることをドキュメント化

---

## 実装スケジュール

### Week 1: Android基盤実装
- [ ] Day 1-2: パーミッション設定、BroadcastReceiver/Worker実装
- [ ] Day 3-4: MethodChannel実装、Flutter統合
- [ ] Day 5: テスト（バックグラウンド動作確認）

### Week 2: 統合とテスト
- [ ] Day 1-2: 既存画面への統合（run_timer_screen, sequence_runner_screen）
- [ ] Day 3: エラーハンドリング、リトライロジック改善
- [ ] Day 4-5: E2Eテスト、バグ修正

### Week 3: ドキュメントとリリース
- [ ] Day 1: ドキュメント作成（README、ユーザーガイド）
- [ ] Day 2-3: リリース準備、最終テスト
- [ ] Day 4-5: リリース、フィードバック収集

### Phase 3 (将来): iOS対応
- [ ] Week 1-2: プッシュ通知サーバーの設計・実装
- [ ] Week 3: iOS側の実装（Silent Push Notification）
- [ ] Week 4: テスト、デバッグ、リリース

---

## テスト計画

### Android テストケース

#### 単体テスト
1. **AlarmManagerスケジュール**
   - 正しい時刻にアラームが設定されるか
   - PendingIntentに正しいデータが含まれるか

2. **BroadcastReceiver**
   - Intentを受信してWorkerが起動するか
   - 不正なデータでクラッシュしないか

3. **SlackNotificationWorker**
   - Slack APIへのHTTPリクエストが正しく送信されるか
   - リトライロジックが動作するか
   - ネットワークエラー時の挙動

#### 統合テスト
1. **バックグラウンド実行**
   - アプリをバックグラウンドに移動してもSlack通知が送信されるか
   - タイマー終了時刻の精度（±5秒以内）

2. **電力管理**
   - Doze modeでも動作するか
   - バッテリーセーバーモードでの挙動

3. **アプリ終了時**
   - アプリを強制終了してもSlack通知が送信されるか

4. **ネットワーク状態**
   - オフライン時のリトライ動作
   - WiFi/モバイルデータ切り替え時

### iOS テストケース
1. **フォールバック動作**
   - アプリ再開時に保留通知が送信されるか

---

## リスクと対策

### リスク1: バッテリー消費
- **リスク**: AlarmManagerの頻繁な使用はバッテリーを消費
- **対策**: 
  - setExactAndAllowWhileIdle()を使用（システム最適化を許可）
  - 不要なアラームは速やかにキャンセル
  - ユーザーにバッテリー使用量を通知

### リスク2: Android 12+のパーミッション
- **リスク**: SCHEDULE_EXACT_ALARMパーミッションが拒否される可能性
- **対策**:
  - パーミッション取得UIの実装
  - パーミッションなしでも動作するフォールバック
  - 設定画面へのディープリンク

### リスク3: Slack API失敗
- **リスク**: ネットワークエラー、Webhook URL無効
- **対策**:
  - WorkManagerの自動リトライ（最大3回、指数バックオフ）
  - エラーログの保存
  - ユーザーへのエラー通知

### リスク4: iOSの制限
- **リスク**: バックグラウンドSlack送信が不可能
- **対策**:
  - 現状維持（アプリ再開時に送信）を明示
  - 将来的なサーバーサイド実装の余地を残す
  - ユーザードキュメントで制約を説明

### リスク5: WorkManager遅延
- **リスク**: BroadcastReceiver→WorkManager移行で数秒の遅延
- **対策**:
  - 遅延を最小化する設定（setExpedited()）
  - ユーザーには「数秒の遅延があり得る」と通知

---

## パフォーマンス考慮事項

### メモリ使用量
- Workerはプロセスごとに実行されるためメモリ効率的
- HTTP通信はOkHttpのコネクションプールで最適化

### ネットワーク使用量
- Slack APIへのリクエストは数KB程度（軽量）
- リトライは最大3回に制限

### バッテリー影響
- AlarmManagerは低消費電力
- WorkManagerはシステム最適化を活用
- 不要なアラームは即座にキャンセル

---

## 完了定義

- [ ] AndroidでバックグラウンドからのSlack通知送信が動作
- [ ] アプリ終了状態でもSlack通知が送信される
- [ ] リトライロジックが正しく動作（最大3回）
- [ ] パーミッション取得UIが実装されている
- [ ] エラーハンドリングが適切に実装されている
- [ ] 既存のrun_timer_screen、sequence_runner_screenに統合
- [ ] 全テストが通過
- [ ] ドキュメントが更新されている
- [ ] iOS版の制約がドキュメント化されている

---

## 参考資料

### Android公式ドキュメント
- [AlarmManager | Android Developers](https://developer.android.com/reference/android/app/AlarmManager)
- [WorkManager | Android Developers](https://developer.android.com/topic/libraries/architecture/workmanager)
- [Schedule exact alarms | Android Developers](https://developer.android.com/training/scheduling/alarms)

### Flutter
- [MethodChannel | Flutter](https://api.flutter.dev/flutter/services/MethodChannel-class.html)
- [Platform Channels | Flutter](https://docs.flutter.dev/platform-integration/platform-channels)

### Slack API
- [Incoming Webhooks | Slack](https://api.slack.com/messaging/webhooks)

---

## 質問・懸念事項

### 質問1: パーミッション取得のタイミング
- Q: SCHEDULE_EXACT_ALARMパーミッションをいつ要求するか？
- A案: 初回タイマー起動時
- B案: 設定画面で明示的に要求
- **決定**: A案（初回タイマー起動時、必要に応じて要求）

### 質問2: iOS版の対応範囲
- Q: iOS版でどこまで実装するか？
- A案: 現状維持（アプリ再開時送信）
- B案: プッシュ通知サーバーの構築
- **決定**: A案（Phase 1-2ではAndroidのみ、iOS版はPhase 3で対応）

### 質問3: エラー通知の方法
- Q: Slack送信失敗時にユーザーにどう通知するか？
- A案: ローカル通知で「Slack送信失敗」を表示
- B案: アプリ再開時にダイアログ表示
- **決定**: A案（ローカル通知で即座にフィードバック）

---

## Phase 3: iOS対応の詳細計画（将来実装）

### アーキテクチャ概要
iOS版のバックグラウンドSlack通知には、プッシュ通知サーバーが必要です。

```
[Flutter App] → [Backend Server] → [APNs] → [iOS Device]
                      ↓
                 [Slack API]
```

### サーバー実装
- **技術スタック**: Node.js / Python / Go など
- **機能**:
  1. タイマースケジュール登録API
  2. 指定時刻にSlack API呼び出し
  3. iOSへのSilent Push送信
  4. リトライ・エラーハンドリング

### iOS実装
- **APNs証明書**: Apple Developer登録が必要
- **Background Modes**: Remote notifications有効化
- **AppDelegate**: Silent Push受信処理
- **MethodChannel**: Flutter ↔ Native通信

### セキュリティ考慮事項
- Slack Webhook URLの暗号化
- サーバー認証（JWT/OAuth2）
- HTTPS通信の強制

### 実装ステップ（Phase 3）
1. バックエンドサーバーの設計・実装
2. APNs証明書の取得・設定
3. iOS側のPush通知実装
4. Flutter側のAPI統合
5. E2Eテスト
6. デプロイ・運用開始
