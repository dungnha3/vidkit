package com.example.video_downloader_app

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.content.res.Configuration
import android.app.PictureInPictureParams
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val DOWNLOAD_METHOD_CHANNEL = "com.example.video_downloader_app/download"
    private val PROGRESS_EVENT_CHANNEL = "com.example.video_downloader_app/progress"
    private val PIP_METHOD_CHANNEL = "com.example.video_downloader_app/pip"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // --- Download Service Channels ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOAD_METHOD_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "startDownload") {
                val url = call.argument<String>("url")
                if (url != null) {
                    val serviceIntent = Intent(this, DownloadService::class.java).apply {
                        putExtra("url", url)
                        val filename = call.argument<String>("filename")
                        putExtra("filename", filename)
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

        // --- Picture-in-Picture Channel ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PIP_METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "enterPip" -> {
                    val width = call.argument<Int>("width") ?: 16
                    val height = call.argument<Int>("height") ?: 9
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val rational = Rational(width, height)
                        val params = PictureInPictureParams.Builder()
                            .setAspectRatio(rational)
                            .build()
                        enterPictureInPictureMode(params)
                    }
                    result.success(null)
                }
                "isPipSupported" -> {
                    result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                }
                else -> result.notImplemented()
            }
        }

        // --- Default Browser Settings Channel ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.video_downloader_app/default_browser").setMethodCallHandler { call, result ->
            if (call.method == "openDefaultBrowserSettings") {
                try {
                    val intent = Intent(android.provider.Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("UNAVAILABLE", "Could not open default apps settings", e.message)
                }
            } else {
                result.notImplemented()
            }
        }

        // --- Audio Extractor Channel ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.video_downloader_app/audio_extractor").setMethodCallHandler { call, result ->
            if (call.method == "extractAudio") {
                val inputPath = call.argument<String>("inputPath")
                val outputPath = call.argument<String>("outputPath")
                if (inputPath != null && outputPath != null) {
                    val success = extractAudio(inputPath, outputPath)
                    if (success) {
                        result.success(outputPath)
                    } else {
                        result.error("EXTRACTION_FAILED", "Failed to extract audio natively", null)
                    }
                } else {
                    result.error("INVALID_ARGS", "Missing inputPath or outputPath", null)
                }
            } else {
                result.notImplemented()
            }
        }

        // --- Security (Screenshot Blocking) Channel ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.videodowload.app/security").setMethodCallHandler { call, result ->
            when (call.method) {
                "enableSecureMode" -> {
                    activity?.window?.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(null)
                }
                "disableSecureMode" -> {
                    activity?.window?.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun extractAudio(inputPath: String, outputPath: String): Boolean {
        var extractor: android.media.MediaExtractor? = null
        var muxer: android.media.MediaMuxer? = null
        try {
            extractor = android.media.MediaExtractor()
            extractor.setDataSource(inputPath)
            
            var audioTrackIndex = -1
            var format: android.media.MediaFormat? = null
            val numTracks = extractor.trackCount
            
            for (i in 0 until numTracks) {
                val trackFormat = extractor.getTrackFormat(i)
                val mime = trackFormat.getString(android.media.MediaFormat.KEY_MIME) ?: ""
                if (mime.startsWith("audio/")) {
                    audioTrackIndex = i
                    format = trackFormat
                    break
                }
            }
            
            if (audioTrackIndex == -1 || format == null) {
                return false
            }
            
            extractor.selectTrack(audioTrackIndex)
            
            muxer = android.media.MediaMuxer(outputPath, android.media.MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val writeTrackIndex = muxer.addTrack(format)
            muxer.start()
            
            val maxBufferSize = format.getInteger(android.media.MediaFormat.KEY_MAX_INPUT_SIZE, 1024 * 1024)
            val buffer = java.nio.ByteBuffer.allocate(maxBufferSize)
            val bufferInfo = android.media.MediaCodec.BufferInfo()
            
            while (true) {
                bufferInfo.offset = 0
                bufferInfo.size = extractor.readSampleData(buffer, 0)
                if (bufferInfo.size < 0) {
                    break
                }
                
                bufferInfo.presentationTimeUs = extractor.sampleTime
                bufferInfo.flags = extractor.sampleFlags
                muxer.writeSampleData(writeTrackIndex, buffer, bufferInfo)
                extractor.advance()
            }
            
            return true
        } catch (e: Exception) {
            android.util.Log.e("AudioExtractor", "Extraction failed: ${e.message}", e)
            return false
        } finally {
            try {
                extractor?.release()
            } catch (_: Exception) {}
            try {
                muxer?.stop()
                muxer?.release()
            } catch (_: Exception) {}
        }
    }

    // Handle Picture-in-Picture lifecycle
    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        // Notify Flutter side about PiP state changes via a simple broadcast
        // or we can handle it through MethodChannel reverse call
    }
}
