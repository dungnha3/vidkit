package com.example.video_downloader_app

import android.content.Context
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.File
import java.io.RandomAccessFile
import java.io.IOException
import java.util.concurrent.TimeUnit
import kotlin.math.min

class DownloadResumeWorker(
    context: Context,
    params: WorkerParameters
) : CoroutineWorker(context, params) {

    private val TAG = "DownloadResumeWorker"
    private val client = OkHttpClient.Builder()
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(60, TimeUnit.SECONDS)
        .build()

    override suspend fun doWork(): Result {
        val url = inputData.getString("url") ?: return Result.failure()
        val filePath = inputData.getString("file_path") ?: return Result.failure()
        val totalSize = inputData.getLong("total_size", -1)
        val chunkSize = inputData.getLong("chunk_size", 5 * 1024 * 1024)

        if (totalSize <= 0) return Result.failure()

        val outputFile = File(filePath)
        if (!outputFile.exists()) return Result.failure()

        val numChunks = ((totalSize + chunkSize - 1) / chunkSize).toInt()

        try {
            for (i in 0 until numChunks) {
                val start = i * chunkSize
                val end = min(start + chunkSize - 1, totalSize - 1)

                val raf = RandomAccessFile(outputFile, "r")
                raf.seek(start)
                val marker = ByteArray(1)
                raf.read(marker)
                raf.close()
                if (marker[0] != 0.toByte()) continue

                val request = Request.Builder()
                    .url(url)
                    .header("Range", "bytes=$start-$end")
                    .build()

                val response = client.newCall(request).execute()
                if (!response.isSuccessful) throw IOException("Resume chunk $i failed: ${response.code}")

                val body = response.body ?: throw IOException("No body for chunk $i")

                RandomAccessFile(outputFile, "rw").use { file ->
                    file.seek(start)
                    body.byteStream().use { input ->
                        val buf = ByteArray(8192)
                        var count: Int
                        while (input.read(buf).also { count = it } != -1) {
                            file.write(buf, 0, count)
                        }
                    }
                }
                Log.d(TAG, "Resumed chunk $i")
            }

            Log.d(TAG, "Resume complete: $filePath")
            return Result.success()
        } catch (e: Exception) {
            Log.e(TAG, "Resume failed", e)
            return Result.retry()
        }
    }
}
