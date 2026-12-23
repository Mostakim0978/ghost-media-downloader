package com.mostakim.ghost.ghost_downloader

import android.content.ContentValues
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val channelName = "com.mostakim.ghost/media_store"
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToGallery" -> {
                        val path = call.argument<String>("path")
                        val fileName = call.argument<String>("fileName")
                        val isAudio = call.argument<Boolean>("isAudio") ?: false
                        if (path.isNullOrBlank() || fileName.isNullOrBlank()) {
                            result.error("INVALID_ARGS", "Missing path or fileName", null)
                            return@setMethodCallHandler
                        }
                        ioExecutor.execute {
                            try {
                                val res = saveMediaToSystemGallery(path, fileName, isAudio)
                                mainHandler.post { result.success(res) }
                            } catch (e: Exception) {
                                mainHandler.post {
                                    result.error("GALLERY_SAVE_FAILED", e.message ?: "Failed to save to gallery", null)
                                }
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun resolveMimeType(fileName: String, isAudio: Boolean): String {
        val lower = fileName.lowercase()
        return when {
            lower.endsWith(".mp3") -> "audio/mpeg"
            lower.endsWith(".m4a") -> "audio/mp4"
            lower.endsWith(".ogg") -> "audio/ogg"
            lower.endsWith(".wav") -> "audio/wav"
            lower.endsWith(".aac") -> "audio/aac"
            lower.endsWith(".webm") -> if (isAudio) "audio/webm" else "video/webm"
            lower.endsWith(".mkv") -> "video/x-matroska"
            lower.endsWith(".mov") -> "video/quicktime"
            isAudio -> "audio/mpeg"
            else -> "video/mp4"
        }
    }

    private fun saveMediaToSystemGallery(
        sourcePath: String,
        fileName: String,
        isAudio: Boolean
    ): Map<String, Any> {
        val srcFile = File(sourcePath)
        if (!srcFile.exists() || srcFile.length() == 0L) {
            throw IllegalStateException("Source media file does not exist")
        }

        val mimeType = resolveMimeType(fileName, isAudio)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val collectionUri = if (isAudio) {
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
            } else {
                MediaStore.Video.Media.EXTERNAL_CONTENT_URI
            }
            val relativeFolder = if (isAudio) {
                "${Environment.DIRECTORY_MUSIC}/GHOST"
            } else {
                "${Environment.DIRECTORY_MOVIES}/GHOST"
            }

            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativeFolder)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }

            val insertedUri = resolver.insert(collectionUri, values)
                ?: throw IllegalStateException("MediaStore failed to allocate entry")

            try {
                resolver.openOutputStream(insertedUri)?.use { out ->
                    FileInputStream(srcFile).use { input ->
                        input.copyTo(out, bufferSize = 64 * 1024)
                    }
                    out.flush()
                } ?: throw IllegalStateException("Unable to open MediaStore output stream")

                val doneValues = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                resolver.update(insertedUri, doneValues, null, null)
            } catch (e: Exception) {
                resolver.delete(insertedUri, null, null)
                throw e
            }

            return mapOf(
                "saved" to true,
                "location" to if (isAudio) "Music/GHOST" else "Gallery (Movies/GHOST)",
                "uri" to insertedUri.toString()
            )
        } else {
            @Suppress("DEPRECATION")
            val baseDir = Environment.getExternalStoragePublicDirectory(
                if (isAudio) Environment.DIRECTORY_MUSIC else Environment.DIRECTORY_MOVIES
            )
            val ghostDir = File(baseDir, "GHOST")
            if (!ghostDir.exists()) {
                ghostDir.mkdirs()
            }
            var destFile = File(ghostDir, fileName)
            var idx = 1
            val dot = fileName.lastIndexOf('.')
            val base = if (dot > 0) fileName.substring(0, dot) else fileName
            val ext = if (dot > 0) fileName.substring(dot) else ""
            while (destFile.exists()) {
                destFile = File(ghostDir, "$base ($idx)$ext")
                idx++
            }
            FileInputStream(srcFile).use { input ->
                FileOutputStream(destFile).use { out ->
                    input.copyTo(out, bufferSize = 64 * 1024)
                    out.flush()
                }
            }
            MediaScannerConnection.scanFile(
                applicationContext,
                arrayOf(destFile.absolutePath),
                arrayOf(mimeType),
                null
            )
            return mapOf(
                "saved" to true,
                "location" to if (isAudio) "Music/GHOST" else "Gallery (Movies/GHOST)",
                "uri" to destFile.absolutePath
            )
        }
    }
}
