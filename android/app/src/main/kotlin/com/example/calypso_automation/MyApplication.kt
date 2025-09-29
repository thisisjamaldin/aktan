package com.example.calypso_automation // Ваше имя пакета

import android.app.Application
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

class MyApplication : Application() {
    lateinit var flutterEngine: FlutterEngine

    override fun onCreate() {
        super.onCreate()
        // Создаем экземпляр FlutterEngine
        flutterEngine = FlutterEngine(this)

        // Запускаем Dart код
        flutterEngine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint.createDefault()
        )

        // Кэшируем FlutterEngine, чтобы AccessibilityService мог его найти
        FlutterEngineCache
            .getInstance()
            .put("my_engine_id", flutterEngine)
    }
}