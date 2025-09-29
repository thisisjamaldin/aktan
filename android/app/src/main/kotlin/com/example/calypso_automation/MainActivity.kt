package com.example.calypso_automation

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.EventChannel
import android.content.Intent
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel


class MainActivity : FlutterActivity() {

    companion object {
        const val ACCESSIBILITY_CHANNEL = "com.example.calypso_automation/accessibility_stream"
        const val SETTINGS_CHANNEL = "com.example.calypso_automation/settings"
    }

    private var eventSink: EventChannel.EventSink? = null

    // Кэшируем движок, чтобы AccessibilityService мог использовать
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Кэшируем движок
        FlutterEngineCache.getInstance().put("my_engine_id", flutterEngine)

        // Настраиваем EventChannel
       EventChannel(flutterEngine.dartExecutor.binaryMessenger, ACCESSIBILITY_CHANNEL)
    .setStreamHandler(object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
            AccessibilityStreamHolder.eventSink = events
        }

        override fun onCancel(arguments: Any?) {
            AccessibilityStreamHolder.eventSink = null
        }
    })
     MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SETTINGS_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "openNotificationSettings") {
                    val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    // Функция для отправки уведомлений в Flutter (можно использовать из сервиса)
    fun sendNotificationToFlutter(packageName: String?, title: String?, content: String?) {
        val data = mapOf(
            "packageName" to packageName,
            "title" to title,
            "content" to content
        )
        eventSink?.success(data)
    }
}
