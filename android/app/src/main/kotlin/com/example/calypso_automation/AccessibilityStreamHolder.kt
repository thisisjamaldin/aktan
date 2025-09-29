package com.example.calypso_automation

import io.flutter.plugin.common.EventChannel

object AccessibilityStreamHolder {
    // Доступ из сервиса
    var eventSink: EventChannel.EventSink? = null
}
