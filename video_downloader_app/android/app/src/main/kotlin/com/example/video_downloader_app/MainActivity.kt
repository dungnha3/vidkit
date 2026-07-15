package com.example.video_downloader_app

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val DOWNLOAD_METHOD_CHANNEL = "com.example.video_downloader_app/download"
    private val PROGRESS_EVENT_CHANNEL = "com.example.video_downloader_app/progress"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // --- Download Service Channels ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOAD_METHOD_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "startDownload") {
                val url = call.argument<String>("url")
                if (url != null) {
                    val serviceIntent = Intent(this, DownloadService::class.java).apply {
                        putExtra("url", url)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(null)
                } else {
                    result.error("INVALID_ARGS", "URL is null", null)
                }
            } else {
                result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, PROGRESS_EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    DownloadService.progressEventSink = events
                }
                override fun onCancel(arguments: Any?) {
                    DownloadService.progressEventSink = null
                }
            }
        )
    }
}
