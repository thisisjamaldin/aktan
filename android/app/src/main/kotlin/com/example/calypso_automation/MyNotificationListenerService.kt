package com.example.calypso_automation

import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import android.app.Notification
import android.os.Bundle
import android.os.Parcelable

class MyNotificationListenerService : NotificationListenerService() {

   override fun onNotificationPosted(sbn: StatusBarNotification?) {
    if (sbn == null) return
    val notification = sbn.notification
    val extras = notification.extras
    val pkg = sbn.packageName

    // Try to extract message text from several possible places
    var messageText: String? = null

    try {
        // 1) android.messages (MessagingStyle) -> usually an Array<Parcelable> of Bundles
        val parcelables = extras.get("android.messages") as? Array<Parcelable>
        if (parcelables != null && parcelables.isNotEmpty()) {
            // take the last message
            val last = parcelables.last()
            if (last is Bundle) {
                val textCs = last["text"] as? CharSequence
                val senderCs = last["sender"] as? CharSequence
                messageText = if (senderCs != null) {
                    "${senderCs}: ${textCs ?: ""}"
                } else {
                    textCs?.toString()
                }
            }
        }

        // 2) android.textLines (array of lines) -> take last line
        if (messageText.isNullOrEmpty()) {
            val lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            if (lines != null && lines.isNotEmpty()) {
                messageText = lines.last().toString()
            }
        }

        // 3) big text (InboxStyle / BigTextStyle)
        if (messageText.isNullOrEmpty()) {
            val big = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            if (!big.isNullOrEmpty()) messageText = big.toString()
        }

        // 4) fallback to normal text
        if (messageText.isNullOrEmpty()) {
            val txt = extras.getCharSequence(Notification.EXTRA_TEXT)
            if (!txt.isNullOrEmpty()) messageText = txt.toString()
        }

        // 5) If still null, maybe this is a group summary notification — log extras for debugging
        if (messageText.isNullOrEmpty()) {
            Log.d("MyNotificationService", "Could not find message body in extras; extras keys: ${extras.keySet()}")
        } else {
            Log.d("MyNotificationService", "Extracted messageText='$messageText' from package=$pkg")
        }
    } catch (e: Exception) {
        Log.w("MyNotificationService", "Error extracting message: ${e.localizedMessage}")
    }

    // Build payload and send to Flutter (using your AccessibilityStreamHolder/eventSink)
        val payload = HashMap<String, String?>()
        payload["packageName"] = pkg
        payload["title"] = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
        payload["content"] = messageText ?: extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""


    Handler(Looper.getMainLooper()).post {
        val sink = AccessibilityStreamHolder.eventSink
        if (sink != null) {
            sink.success(payload)
            Log.d("MyNotificationService", "Sent event to Flutter: $payload")
        } else {
            Log.d("MyNotificationService", "No Flutter EventSink available - not sending")
        }
    }
}


    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        Log.d("MyNotificationService", "Notification removed: $sbn")
    }
}
