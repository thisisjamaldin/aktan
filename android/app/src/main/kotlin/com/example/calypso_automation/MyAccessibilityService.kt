package com.example.calypso_automation

import android.accessibilityservice.AccessibilityService
import android.app.Notification
import android.view.accessibility.AccessibilityEvent
import io.flutter.plugin.common.EventChannel
import io.flutter.embedding.engine.FlutterEngineCache

class MyAccessibilityService : AccessibilityService() {

    private var eventSink: EventChannel.EventSink? = null

    override fun onCreate() {
        super.onCreate()

        val flutterEngine = FlutterEngineCache.getInstance().get("my_engine_id")

        flutterEngine?.let {
            EventChannel(it.dartExecutor.binaryMessenger, "com.example.calypso_automation/accessibility_stream")
                .setStreamHandler(object : EventChannel.StreamHandler {
                    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                        eventSink = events
                    }

                    override fun onCancel(arguments: Any?) {
                        eventSink = null
                    }
                })
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType == AccessibilityEvent.TYPE_NOTIFICATION_STATE_CHANGED) {
            val packageName = event.packageName?.toString() ?: ""
            val parcelable = event.parcelableData
            if (parcelable is Notification) {
                val notification = parcelable
                val title = notification.extras?.getString("android.title") ?: ""
                val content = notification.extras?.getCharSequence("android.text")?.toString() ?: ""

                val notificationData = mapOf(
                    "packageName" to packageName,
                    "title" to title,
                    "content" to content
                )
                eventSink?.success(notificationData)
            }
        }
    }

    override fun onInterrupt() {}
}
