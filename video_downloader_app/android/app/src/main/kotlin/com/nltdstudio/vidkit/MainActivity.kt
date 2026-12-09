package com.nltdstudio.vidkit

import android.content.Intent
import android.content.ContentUris
import android.content.ContentValues
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.PowerManager
import android.content.res.Configuration
import android.app.PictureInPictureParams
import android.provider.MediaStore
import android.provider.Settings
import android.util.Rational
import android.os.StatFs
import android.webkit.MimeTypeMap
import android.content.SharedPreferences
import android.system.Os
import androidx.core.content.FileProvider
import java.util.UUID
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val PIP_METHOD_CHANNEL = "com.nltdstudio.vidkit/pip"
    private val publicationPreferencesName = "vidkit_publications"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // --- Picture-in-Picture Channel ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PIP_METHOD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "enterPip" -> {
                    val width = call.argument<Int>("width") ?: 16
                    val height = call.argument<Int>("height") ?: 9
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                        result.error("UNSUPPORTED", "Picture in picture requires Android O or newer", null)
                        return@setMethodCallHandler
                    }
                    if (!packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    if (width <= 0 || height <= 0) {
                        result.error("INVALID_ARGS", "Picture in picture aspect ratio must be positive", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val ratio = width.toDouble() / height.toDouble()
                        val rational = when {
                            ratio > 2.39 -> Rational(239, 100)
                            ratio < 1.0 / 2.39 -> Rational(100, 239)
                            else -> Rational(width, height)
                        }
                        val params = PictureInPictureParams.Builder()
                            .setAspectRatio(rational)
                            .build()
                        result.success(enterPictureInPictureMode(params))
                    } catch (e: Exception) {
                        result.error("PIP_FAILED", e.message, null)
                    }
                }
                "isPipSupported" -> {
                    result.success(
                        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                    )
                }
                else -> result.notImplemented()
            }
        }

        // --- Default Browser Settings Channel ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nltdstudio.vidkit/default_browser").setMethodCallHandler { call, result ->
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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nltdstudio.vidkit/audio_extractor").setMethodCallHandler { call, result ->
            if (call.method == "extractAudio") {
                val inputPath = call.argument<String>("inputPath")
                val outputPath = call.argument<String>("outputPath")
                if (inputPath != null && outputPath != null) {
                    if (sameCanonicalPath(inputPath, outputPath)) {
                        result.error(
                            "INVALID_ARGS",
                            "Input and output paths must refer to different files",
                            null
                        )
                        return@setMethodCallHandler
                    }
                    Thread {
                        val success = extractAudio(inputPath, outputPath)
                        runOnUiThread {
                            if (success) {
                                result.success(outputPath)
                            } else {
                                result.error("EXTRACTION_FAILED", "Failed to extract audio natively", null)
                            }
                        }
                    }.start()
                } else {
                    result.error("INVALID_ARGS", "Missing inputPath or outputPath", null)
                }
            } else {
                result.notImplemented()
            }
        }

        // --- Security (Screenshot Blocking) Channel ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nltdstudio.vidkit/security").setMethodCallHandler { call, result ->
            when (call.method) {
                "enableSecureMode" -> {
                    window?.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(null)
                }
                "disableSecureMode" -> {
                    window?.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // --- Named share targets with generic chooser fallback ---
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nltdstudio.vidkit/target_share").setMethodCallHandler { call, result ->
            if (call.method != "shareToApp") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val filePath = call.argument<String>("filePath")
            val packageName = call.argument<String>("packageName")
            val text = call.argument<String>("text")
            if (filePath.isNullOrBlank() || packageName.isNullOrBlank()) {
                result.error("INVALID_ARGS", "A file and target package are required", null)
                return@setMethodCallHandler
            }
            try {
                val file = File(filePath)
                if (!file.exists() || !file.isFile) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                val uri = FileProvider.getUriForFile(
                    this,
                    "${applicationContext.packageName}.fileprovider",
                    file
                )
                val intent = Intent(Intent.ACTION_SEND).apply {
                    type = mimeTypeFor(file.name, "video")
                    putExtra(Intent.EXTRA_STREAM, uri)
                    if (!text.isNullOrBlank()) putExtra(Intent.EXTRA_TEXT, text)
                    setPackage(packageName)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                if (intent.resolveActivity(packageManager) == null) {
                    result.success(false)
                } else {
                    startActivity(intent)
                    result.success(true)
                }
            } catch (_: Exception) {
                result.success(false)
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nltdstudio.vidkit/battery_optimization").setMethodCallHandler { call, result ->
            when (call.method) {
                "isIgnoringBatteryOptimizations" -> {
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                        result.success(true)
                    } else {
                        val powerManager = getSystemService(POWER_SERVICE) as PowerManager
                        result.success(powerManager.isIgnoringBatteryOptimizations(packageName))
                    }
                }
                "openBatteryOptimizationSettings" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        result.success(null)
                    } catch (error: Exception) {
                        result.error("UNAVAILABLE", "Could not open battery optimization settings", error.message)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nltdstudio.vidkit/storage").setMethodCallHandler { call, result ->
            if (call.method != "getFreeBytes") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            if (path.isNullOrBlank()) {
                result.error("INVALID_PATH", "A storage path is required", null)
                return@setMethodCallHandler
            }
            try {
                result.success(StatFs(File(path).absolutePath).availableBytes)
            } catch (error: Exception) {
                result.error("STORAGE_UNAVAILABLE", "Available storage could not be determined", null)
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nltdstudio.vidkit/media_store").setMethodCallHandler { call, result ->
            val mediaType = call.argument<String>("mediaType")
                ?: if (call.argument<Boolean>("isAudioOnly") == true) "audio" else "video"
            when (call.method) {
                "getPublicDirectory" -> result.success(publicMediaDirectory(mediaType).absolutePath)
                "requiresLegacyWritePermission" -> result.success(
                    Build.VERSION.SDK_INT <= Build.VERSION_CODES.P &&
                        checkSelfPermission(android.Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED
                )
                "publish" -> {
                    val sourcePath = call.argument<String>("sourcePath")
                    if (sourcePath.isNullOrBlank()) {
                        result.error("INVALID_PATH", "A source path is required", null)
                    } else {
                        Thread {
                            try {
                                val publishedPath = publishMedia(File(sourcePath), mediaType)
                                runOnUiThread { result.success(publishedPath) }
                            } catch (error: Exception) {
                                runOnUiThread {
                                    result.error(
                                        "PUBLISH_FAILED",
                                        error.message ?: "Media could not be published",
                                        null
                                    )
                                }
                            }
                        }.start()
                    }
                }
                "preparePublication" -> {
                    val sourcePath = call.argument<String>("sourcePath")
                    if (sourcePath.isNullOrBlank()) {
                        result.error("INVALID_PATH", "A source path is required", null)
                    } else {
                        try {
                            result.success(preparePublication(File(sourcePath), mediaType))
                        } catch (error: Exception) {
                            result.error("PREPARE_FAILED", error.message ?: "Media destination could not be prepared", null)
                        }
                    }
                }
                "commitPublication" -> {
                    val sourcePath = call.argument<String>("sourcePath")
                    val publicationId = call.argument<String>("publicationId")
                    val publicationPath = call.argument<String>("publicationPath")
                    if (sourcePath.isNullOrBlank() || publicationId.isNullOrBlank() || publicationPath.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "A source and publication identity are required", null)
                    } else {
                        Thread {
                            try {
                                val publishedPath = commitPublication(File(sourcePath), publicationId, publicationPath, mediaType)
                                runOnUiThread { result.success(publishedPath) }
                            } catch (error: Exception) {
                                runOnUiThread { result.error("COMMIT_FAILED", error.message ?: "Media could not be published", null) }
                            }
                        }.start()
                    }
                }
                "inspectPublication" -> {
                    val publicationId = call.argument<String>("publicationId")
                    val publicationPath = call.argument<String>("publicationPath")
                    if (publicationId.isNullOrBlank() || publicationPath.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "A publication identity is required", null)
                    } else {
                        try {
                            result.success(inspectPublication(publicationId, publicationPath))
                        } catch (error: Exception) {
                            result.error("INSPECT_FAILED", error.message ?: "Publication could not be inspected", null)
                        }
                    }
                }
                "abandonPublication" -> {
                    val publicationId = call.argument<String>("publicationId")
                    val publicationPath = call.argument<String>("publicationPath")
                    if (publicationId.isNullOrBlank() || publicationPath.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "A publication identity is required", null)
                    } else {
                        try {
                            abandonPublication(publicationId, publicationPath)
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("ABANDON_FAILED", error.message ?: "Publication could not be abandoned", null)
                        }
                    }
                }
                "deletePublicMedia" -> {
                    val path = call.argument<String>("path")
                    if (path.isNullOrBlank()) {
                        result.error("INVALID_PATH", "A media path is required", null)
                    } else {
                        Thread {
                            try {
                                val deleted = deletePublicMedia(path)
                                runOnUiThread { result.success(deleted) }
                            } catch (error: Exception) {
                                runOnUiThread {
                                    result.error(
                                        "DELETE_FAILED",
                                        error.message ?: "Public media could not be deleted",
                                        null
                                    )
                                }
                            }
                        }.start()
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun publicMediaDirectory(mediaType: String): File {
        val root = Environment.getExternalStoragePublicDirectory(
            when (mediaType) {
                "audio" -> Environment.DIRECTORY_MUSIC
                "image" -> Environment.DIRECTORY_PICTURES
                else -> Environment.DIRECTORY_MOVIES
            }
        )
        return File(root, "VidKit")
    }

    private fun publishMedia(source: File, mediaType: String): String {
        require(source.exists() && source.isFile) { "The downloaded file no longer exists" }
        require(source.length() > 0L) { "The downloaded file is empty" }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            if (checkSelfPermission(android.Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                throw SecurityException("Storage permission is required")
            }
            val directory = publicMediaDirectory(mediaType)
            if (!directory.exists() && !directory.mkdirs()) {
                throw IllegalStateException("The public media directory could not be created")
            }
            val destination = uniqueLegacyFile(directory, source.name)
            source.copyTo(destination, overwrite = false)
            MediaScannerConnection.scanFile(
                this,
                arrayOf(destination.absolutePath),
                arrayOf(mimeTypeFor(destination.name, mediaType)),
                null
            )
            if (!source.delete()) source.deleteOnExit()
            return destination.absolutePath
        }

        val resolver = contentResolver
        val collection = mediaCollection(mediaType)
        val relativePath = relativeMediaPath(mediaType)
        val displayName = uniqueMediaStoreName(collection, relativePath, source.name)
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeTypeFor(displayName, mediaType))
            put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val uri = resolver.insert(collection, values)
            ?: throw IllegalStateException("MediaStore could not create the destination")
        try {
            resolver.openOutputStream(uri, "w")?.use { output ->
                source.inputStream().use { input -> input.copyTo(output) }
            } ?: throw IllegalStateException("MediaStore could not open the destination")

            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            if (resolver.update(uri, values, null, null) != 1) {
                throw IllegalStateException("MediaStore could not finish publishing the file")
            }

            val path = resolver.query(
                uri,
                arrayOf(MediaStore.MediaColumns.DATA),
                null,
                null,
                null
            )?.use { cursor ->
                if (!cursor.moveToFirst()) null
                else cursor.getString(cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DATA))
            } ?: throw IllegalStateException("MediaStore did not return the saved path")

            if (!source.delete()) source.deleteOnExit()
            return path
        } catch (error: Exception) {
            resolver.delete(uri, null, null)
            throw error
        }
    }

    private fun publicationPreferences(): SharedPreferences =
        getSharedPreferences(publicationPreferencesName, MODE_PRIVATE)

    private fun preparePublication(source: File, mediaType: String): Map<String, String> {
        require(source.exists() && source.isFile) { "The downloaded file no longer exists" }
        require(source.length() > 0L) { "The downloaded file is empty" }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            if (checkSelfPermission(android.Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                throw SecurityException("Storage permission is required")
            }
            val directory = publicMediaDirectory(mediaType)
            if (!directory.exists() && !directory.mkdirs()) {
                throw IllegalStateException("The public media directory could not be created")
            }
            val token = "VAULT_PUB_${UUID.randomUUID()}"
            val candidate = uniqueLegacyFile(directory, source.name)
            val staging = File(directory, ".vidkit_pending_${token}_${source.name}")
            if (!staging.createNewFile()) throw IllegalStateException("Could not reserve publication staging")
            try {
                staging.writeText("VIDKIT_PUBLICATION:$token")
            } catch (error: Exception) {
                staging.delete()
                throw error
            }
            val persisted = publicationPreferences().edit()
                .putString("$token:staging", staging.absolutePath)
                .putString("$token:candidate", candidate.absolutePath)
                .putString("$token:state", "prepared")
                .commit()
            if (!persisted) {
                staging.delete()
                throw IllegalStateException("Publication journal could not be persisted")
            }
            return mapOf("id" to token, "path" to candidate.absolutePath)
        }

        val resolver = contentResolver
        val collection = mediaCollection(mediaType)
        val relativePath = relativeMediaPath(mediaType)
        val displayName = uniqueMediaStoreName(collection, relativePath, source.name)
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeTypeFor(displayName, mediaType))
            put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val uri = resolver.insert(collection, values)
            ?: throw IllegalStateException("MediaStore could not create the destination")
        val path = mediaStorePath(uri)
        if (path.isNullOrBlank()) {
            resolver.delete(uri, null, null)
            throw IllegalStateException("MediaStore did not return the destination path")
        }
        return mapOf("id" to uri.toString(), "path" to path)
    }

    private fun commitPublication(
        source: File,
        publicationId: String,
        publicationPath: String,
        mediaType: String
    ): String {
        require(source.exists() && source.isFile) { "The downloaded file no longer exists" }
        require(source.length() > 0L) { "The downloaded file is empty" }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val preferences = publicationPreferences()
            val staging = preferences.getString("$publicationId:staging", null)?.let(::File)
                ?: throw IllegalStateException("Publication staging is missing")
            val candidate = preferences.getString("$publicationId:candidate", publicationPath)?.let(::File)
                ?: throw IllegalStateException("Publication destination is missing")
            val currentState = preferences.getString("$publicationId:state", null)
            if (currentState == "published" && candidate.exists() && candidate.length() > 0L) {
                if (source.exists() && source.absolutePath != candidate.absolutePath) {
                    if (!source.delete()) source.deleteOnExit()
                }
                return candidate.absolutePath
            }
            require(currentState == "prepared") { "Publication is no longer pending" }
            require(staging.readText() == "VIDKIT_PUBLICATION:$publicationId") {
                "Publication staging is no longer owned"
            }
            source.inputStream().use { input ->
                staging.outputStream().use { output -> input.copyTo(output) }
            }
            require(staging.length() == source.length()) { "Publication staging is incomplete" }
            try {
                // A hard-link claim is atomic and never replaces an existing
                // competitor. Removing the staging name afterwards completes
                // the same-inode move without a replace-rename.
                Os.link(staging.absolutePath, candidate.absolutePath)
            } catch (error: Exception) {
                if (candidate.exists()) {
                    throw IllegalStateException("Publication destination is already occupied", error)
                }
                throw error
            }
            if (!staging.delete() && staging.exists()) {
                throw IllegalStateException("Publication staging could not be released")
            }
            preferences.edit()
                .putString("$publicationId:state", "published")
                .commit()
            if (!source.delete()) source.deleteOnExit()
            MediaScannerConnection.scanFile(this, arrayOf(candidate.absolutePath), arrayOf(mimeTypeFor(candidate.name, mediaType)), null)
            return candidate.absolutePath
        }

        val uri = Uri.parse(publicationId)
        val resolver = contentResolver
        val probe = inspectPublication(publicationId, publicationPath)
        if ((probe["state"] == "published") && !probe["path"].isNullOrBlank()) {
            if (source.exists()) {
                if (!source.delete()) source.deleteOnExit()
            }
            return probe["path"]!!
        }
        resolver.openOutputStream(uri, "w")?.use { output ->
            source.inputStream().use { input -> input.copyTo(output) }
        } ?: throw IllegalStateException("MediaStore could not open the destination")
        val copiedSize = resolver.query(
            uri,
            arrayOf(MediaStore.MediaColumns.SIZE),
            null,
            null,
            null
        )?.use { cursor ->
            if (!cursor.moveToFirst()) 0L
            else cursor.getLong(cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.SIZE))
        } ?: 0L
        require(copiedSize > 0L) { "MediaStore destination is empty" }
        val values = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
        if (resolver.update(uri, values, null, null) != 1) {
            throw IllegalStateException("MediaStore could not finish publishing the file")
        }
        val publishedProbe = inspectPublication(publicationId, publicationPath)
        require(publishedProbe["state"] == "published") {
            "MediaStore publication did not become durable"
        }
        val path = publishedProbe["path"] ?: publicationPath
        require(path.isNotBlank()) { "MediaStore did not return the saved path" }
        if (!source.delete()) source.deleteOnExit()
        return path
    }

    private fun inspectPublication(publicationId: String, publicationPath: String): Map<String, String?> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val preferences = publicationPreferences()
            val state = preferences.getString("$publicationId:state", null)
            val staging = preferences.getString("$publicationId:staging", null)?.let(::File)
            val candidate = preferences.getString("$publicationId:candidate", publicationPath)?.let(::File)
            return when {
                state == "published" && candidate != null && candidate.exists() && candidate.length() > 0L -> mapOf("state" to "published", "path" to candidate.absolutePath)
                state == "prepared" && staging != null && !staging.exists() && candidate != null && candidate.exists() && candidate.length() > 0L -> mapOf("state" to "published", "path" to candidate.absolutePath)
                state == "prepared" && staging != null && staging.exists() -> mapOf("state" to "prepared", "path" to candidate?.absolutePath)
                else -> mapOf("state" to "missing", "path" to null)
            }
        }
        val uri = Uri.parse(publicationId)
        return contentResolver.query(uri, arrayOf(MediaStore.MediaColumns.IS_PENDING, MediaStore.MediaColumns.SIZE, MediaStore.MediaColumns.DATA), null, null, null)?.use { cursor ->
            if (!cursor.moveToFirst()) return@use mapOf("state" to "missing", "path" to null)
            val pending = cursor.getInt(cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.IS_PENDING))
            val size = cursor.getLong(cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.SIZE))
            val dataIndex = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
            val path = if (dataIndex >= 0) cursor.getString(dataIndex) else publicationPath
            if (pending == 1) mapOf("state" to "prepared", "path" to path)
            else if (size > 0L) mapOf("state" to "published", "path" to path)
            else mapOf("state" to "missing", "path" to null)
        } ?: mapOf("state" to "missing", "path" to null)
    }

    private fun abandonPublication(publicationId: String, publicationPath: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val preferences = publicationPreferences()
            val probe = inspectPublication(publicationId, publicationPath)
            if (probe["state"] == "published") return
            if (preferences.getString("$publicationId:state", null) == "prepared") {
                preferences.getString("$publicationId:staging", null)?.let(::File)?.delete()
                preferences.edit()
                    .remove("$publicationId:staging")
                    .remove("$publicationId:candidate")
                    .remove("$publicationId:state")
                    .commit()
            }
            return
        }
        val uri = Uri.parse(publicationId)
        val probe = inspectPublication(publicationId, publicationPath)
        if (probe["state"] == "prepared" || probe["state"] == "missing") {
            contentResolver.delete(uri, null, null)
        }
    }

    private fun mediaStorePath(uri: Uri): String? {
        return contentResolver.query(uri, arrayOf(MediaStore.MediaColumns.DATA), null, null, null)?.use { cursor ->
            if (!cursor.moveToFirst()) null
            else {
                val index = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
                if (index < 0) null else cursor.getString(index)
            }
        }
    }

    private fun uniqueMediaStoreName(collection: Uri, relativePath: String, originalName: String): String {
        var candidate = originalName
        var suffix = 1
        while (contentResolver.query(
                collection,
                arrayOf(MediaStore.MediaColumns._ID),
                "${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND ${MediaStore.MediaColumns.RELATIVE_PATH} = ?",
                arrayOf(candidate, relativePath),
                null
            )?.use { it.moveToFirst() } == true) {
            candidate = suffixedName(originalName, suffix++)
        }
        return candidate
    }

    private fun uniqueLegacyFile(directory: File, originalName: String): File {
        var candidate = File(directory, originalName)
        var suffix = 1
        while (candidate.exists()) {
            candidate = File(directory, suffixedName(originalName, suffix++))
        }
        return candidate
    }

    private fun suffixedName(name: String, suffix: Int): String {
        val dot = name.lastIndexOf('.')
        return if (dot > 0) {
            "${name.substring(0, dot)} ($suffix)${name.substring(dot)}"
        } else {
            "$name ($suffix)"
        }
    }

    private fun mediaCollection(mediaType: String): Uri = when (mediaType) {
        "audio" -> MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        "image" -> MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        else -> MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
    }

    private fun relativeMediaPath(mediaType: String): String = when (mediaType) {
        "audio" -> "${Environment.DIRECTORY_MUSIC}/VidKit/"
        "image" -> "${Environment.DIRECTORY_PICTURES}/VidKit/"
        else -> "${Environment.DIRECTORY_MOVIES}/VidKit/"
    }

    private fun deletePublicMedia(rawPath: String): Boolean {
        val file = File(rawPath)
        val candidates = linkedSetOf(file.absolutePath)
        try {
            candidates.add(file.canonicalPath)
        } catch (_: java.io.IOException) {}

        val managedRoots = listOf("video", "audio", "image").map { type ->
            val dir = publicMediaDirectory(type)
            try {
                dir.canonicalPath
            } catch (_: java.io.IOException) {
                dir.absolutePath
            }
        }
        val isManagedPublicFile = candidates.any { candidate ->
            managedRoots.any { root ->
                candidate == root || candidate.startsWith("$root${File.separator}")
            }
        }
        if (!isManagedPublicFile) {
            return false
        }

        var deletedRows = 0
        val collections = listOf(
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        )
        for (collection in collections) {
            for (candidate in candidates) {
                contentResolver.query(
                    collection,
                    arrayOf(MediaStore.MediaColumns._ID),
                    "${MediaStore.MediaColumns.DATA} = ?",
                    arrayOf(candidate),
                    null
                )?.use { cursor ->
                    val idIndex = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                    while (cursor.moveToNext()) {
                        val itemUri = ContentUris.withAppendedId(collection, cursor.getLong(idIndex))
                        deletedRows += contentResolver.delete(itemUri, null, null)
                    }
                }
            }
        }

        if (file.exists()) {
            file.delete()
        }
        return deletedRows > 0 || !file.exists()
    }

    private fun mimeTypeFor(name: String, mediaType: String): String {
        val extension = name.substringAfterLast('.', "").lowercase()
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension)
            ?: when (mediaType) {
                "audio" -> "audio/mpeg"
                "image" -> "image/jpeg"
                else -> "video/mp4"
            }
    }

    private fun extractAudio(inputPath: String, outputPath: String): Boolean {
        if (sameCanonicalPath(inputPath, outputPath)) return false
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
            
            val rawMaxSize = if (format.containsKey(android.media.MediaFormat.KEY_MAX_INPUT_SIZE)) {
                format.getInteger(android.media.MediaFormat.KEY_MAX_INPUT_SIZE)
            } else {
                1024 * 1024
            }
            val maxBufferSize = rawMaxSize.coerceAtLeast(1024 * 1024)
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

    private fun sameCanonicalPath(first: String, second: String): Boolean {
        return try {
            File(first).canonicalFile == File(second).canonicalFile
        } catch (_: java.io.IOException) {
            File(first).absoluteFile == File(second).absoluteFile
        }
    }

    // Handle Picture-in-Picture lifecycle
    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        // Notify Flutter side about PiP state changes via a simple broadcast
        // or we can handle it through MethodChannel reverse call
    }
}
