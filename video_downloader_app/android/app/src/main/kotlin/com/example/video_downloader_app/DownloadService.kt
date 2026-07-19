package com.example.video_downloader_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.os.Environment
import android.provider.MediaStore
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.work.*
import io.flutter.plugin.common.EventChannel
import kotlinx.coroutines.*
import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.io.IOException
import java.util.concurrent.TimeUnit
import kotlin.math.min

data class ChunkInfo(
    val index: Int,
    val startByte: Long,
    val endByte: Long,
    var downloaded: Long = 0
)

class DownloadService : Service() {

    private val serviceJob = Job()
    private val serviceScope = CoroutineScope(Dispatchers.IO + serviceJob)
    private val TAG = "DownloadService"
    private val NOTIFICATION_ID = 1
    private val CHANNEL_ID = "DownloadChannel"

    private val client = OkHttpClient.Builder()
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(60, TimeUnit.SECONDS)
        .build()

    companion object {
        var progressEventSink: EventChannel.EventSink? = null
    }

    private var lastUpdateTime = 0L
    private var lastBytesDownloaded = 0L
    private var currentSpeed = "0 KB/s"

    private fun formatSpeed(bytesPerSec: Double): String {
        return when {
            bytesPerSec >= 1024 * 1024 -> String.format("%.2f MB/s", bytesPerSec / (1024 * 1024))
            bytesPerSec >= 1024 -> String.format("%.2f KB/s", bytesPerSec / 1024)
            else -> String.format("%.0f B/s", bytesPerSec)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val url = intent?.getStringExtra("url") ?: return START_NOT_STICKY
        val filename = intent?.getStringExtra("filename")

        lastUpdateTime = System.currentTimeMillis()
        lastBytesDownloaded = 0L
        currentSpeed = "0 KB/s"

        createNotificationChannel()
        startForeground(NOTIFICATION_ID, createNotification("Starting...", 0))

        serviceScope.launch {
            try {
                downloadChunked(url, filename)
            } catch (e: Exception) {
                Log.e(TAG, "Download failed", e)
                sendProgress(0.0, "Error: ${e.message}", "0 KB/s")
            } finally {
                stopForeground(true)
                stopSelf()
            }
        }
        return START_STICKY
    }

    private suspend fun downloadChunked(url: String, customFilename: String?) {
        withContext(Dispatchers.IO) {
            val headRequest = Request.Builder().url(url).head().build()
            val headResponse = client.newCall(headRequest).execute()
            val totalSize = headResponse.body?.contentLength() ?: -1L
            headResponse.close()

            if (totalSize <= 0) {
                // Server didn't return Content-Length — fallback to single-stream download
                downloadSingleStream(url, customFilename)
                return@withContext
            }

            var finalFileName = customFilename ?: url.substringAfterLast('/').substringBefore('?').takeIf { it.isNotBlank() } ?: "video_${System.currentTimeMillis()}"
            if (!finalFileName.contains(".")) finalFileName += ".mp4"

            val outputFile = File(getExternalFilesDir(null), finalFileName)
            val chunkSize = 5 * 1024 * 1024L
            val numChunks = ((totalSize + chunkSize - 1) / chunkSize).toInt()
            val chunks = List(numChunks) { i ->
                val start = i * chunkSize
                val end = min(start + chunkSize - 1, totalSize - 1)
                ChunkInfo(i, start, end)
            }

            // Pre-allocate file
            RandomAccessFile(outputFile, "rw").use { it.setLength(totalSize) }

            var totalDownloaded = 0L
            for (chunk in chunks) {
                if (serviceJob.isCancelled) break
                try {
                    val request = Request.Builder()
                        .url(url)
                        .header("Range", "bytes=${chunk.startByte}-${chunk.endByte}")
                        .build()

                    val response = client.newCall(request).execute()
                    if (!response.isSuccessful) throw IOException("Chunk ${chunk.index} failed: ${response.code}")

                    val body = response.body ?: throw IOException("No body for chunk ${chunk.index}")

                    RandomAccessFile(outputFile, "rw").use { file ->
                        file.seek(chunk.startByte)
                        body.byteStream().use { input ->
                            val buf = ByteArray(8192)
                            var count: Int
                            while (input.read(buf).also { count = it } != -1) {
                                if (serviceJob.isCancelled) return@withContext
                                file.write(buf, 0, count)
                                chunk.downloaded += count
                                totalDownloaded += count

                                val now = System.currentTimeMillis()
                                val timeDiff = now - lastUpdateTime
                                if (timeDiff >= 1000) {
                                    val bytesDiff = totalDownloaded - lastBytesDownloaded
                                    val speedBps = bytesDiff * 1000.0 / timeDiff
                                    currentSpeed = formatSpeed(speedBps)
                                    lastUpdateTime = now
                                    lastBytesDownloaded = totalDownloaded

                                    val pct = totalDownloaded * 100.0 / totalSize
                                    sendProgress(pct, "Downloading...", currentSpeed)
                                    updateNotification("Downloading...", pct.toInt())
                                }
                            }
                        }
                    }

                    totalDownloaded += chunk.endByte - chunk.startByte + 1
                    val pct = totalDownloaded * 100.0 / totalSize
                    sendProgress(pct, "Downloading...", currentSpeed)
                    updateNotification("Downloading...", pct.toInt())
                } catch (e: Exception) {
                    Log.e(TAG, "Chunk ${chunk.index} failed, queueing resume", e)
                    enqueueResume(url, outputFile.absolutePath, totalSize, chunkSize)
                    sendProgress(0.0, "Interrupted — background resume queued", "0 KB/s")
                    return@withContext
                }
            }

            // Copy to public Movies folder
            val savedPath = copyToDownloads(outputFile)
            sendProgress(100.0, "Saved: $savedPath", "0 KB/s")
            Log.i(TAG, "File saved to: $savedPath")
            updateNotification("Completed", 100)
        }
    }

    /** Returns the human-readable path string where the file is accessible. */
    private fun copyToDownloads(file: File): String {
        // Always succeed: file is already in private storage
        // Try to make it visible in public Downloads folder
        return try {
            val targetDir: File
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                // Use MediaStore API — no file path, but visible in gallery/file managers
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, file.name)
                    put(MediaStore.Downloads.MIME_TYPE, "video/mp4")
                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/VideoDownload")
                }
                val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                if (uri != null) {
                    contentResolver.openOutputStream(uri)?.use { out ->
                        file.inputStream().use { `in` -> `in`.copyTo(out) }
                    }
                    "${Environment.DIRECTORY_DOWNLOADS}/VideoDownload/${file.name}"
                } else {
                    // Fallback: file is in app-private directory
                    file.absolutePath
                }
            } else {
                targetDir = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS + "/VideoDownload")!!
                targetDir.mkdirs()
                val target = File(targetDir, file.name)
                file.copyTo(target, overwrite = true)
                target.absolutePath
            }
        } catch (e: Exception) {
            Log.e(TAG, "copy failed", e)
            file.absolutePath
        }
    }

    private suspend fun downloadSingleStream(url: String, customFilename: String?) {
        var finalFileName = customFilename ?: url.substringAfterLast('/').substringBefore('?').takeIf { it.isNotBlank() } ?: "video_${System.currentTimeMillis()}"
        if (!finalFileName.contains(".")) finalFileName += ".mp4"

        val outputFile = File(getExternalFilesDir(null), finalFileName)

        val request = Request.Builder().url(url).build()
        val response = client.newCall(request).execute()
        if (!response.isSuccessful) throw IOException("Server returned ${response.code}")

        val body = response.body ?: throw IOException("No body")
        body.byteStream().use { input ->
            FileOutputStream(outputFile).use { output ->
                val buf = ByteArray(8192)
                var count: Int
                var downloaded = 0L
                while (input.read(buf).also { count = it } != -1) {
                    output.write(buf, 0, count)
                    downloaded += count

                    val now = System.currentTimeMillis()
                    val timeDiff = now - lastUpdateTime
                    if (timeDiff >= 1000) {
                        val bytesDiff = downloaded - lastBytesDownloaded
                        val speedBps = bytesDiff * 1000.0 / timeDiff
                        currentSpeed = formatSpeed(speedBps)
                        lastUpdateTime = now
                        lastBytesDownloaded = downloaded
                        sendProgress(0.0, "Downloaded ${downloaded / 1024} KB", currentSpeed)
                    }
                }
            }
        }
        val savedPath = copyToDownloads(outputFile)
        sendProgress(100.0, "Saved: $savedPath", "0 KB/s")
        updateNotification("Completed", 100)
    }

    private fun enqueueResume(url: String, filePath: String, totalSize: Long, chunkSize: Long) {
        val inputData = workDataOf(
            "url" to url,
            "file_path" to filePath,
            "total_size" to totalSize,
            "chunk_size" to chunkSize
        )
        val request = OneTimeWorkRequestBuilder<DownloadResumeWorker>()
            .setInputData(inputData)
            .setConstraints(Constraints.Builder()
                .setRequiredNetworkType(NetworkType.CONNECTED).build())
            .addTag("download_resume")
            .build()
        WorkManager.getInstance(this).enqueue(request)
    }

    private fun sendProgress(progress: Double, status: String, speed: String = "0 KB/s") {
        MainScope().launch {
            progressEventSink?.success(mapOf("progress" to progress, "status" to status, "speed" to speed))
        }
    }

    private fun updateNotification(text: String, progress: Int) {
        val mgr = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        mgr.notify(NOTIFICATION_ID, createNotification(text, progress))
    }

    private fun createNotification(text: String, progress: Int): Notification {
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Downloading File")
            .setContentText(text)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setOnlyAlertOnce(true)
            .apply { if (progress >= 0) setProgress(100, progress, false) }
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID, "Download Channel",
                NotificationManager.IMPORTANCE_LOW
            )
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(channel)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        serviceJob.cancel()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
