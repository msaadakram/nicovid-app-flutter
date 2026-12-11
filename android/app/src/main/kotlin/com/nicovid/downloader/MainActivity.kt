package com.nicovid.downloader

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import com.yausername.ffmpeg.FFmpeg
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLRequest
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "nicovid/storage"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveToDownloads" -> {
                    val path = call.argument<String>("path")
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val subDir = call.argument<String>("subDir") ?: "NicoVid"
                    if (path == null || fileName == null) {
                        result.error("invalid_args", "path and fileName are required", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val savedPath = saveToDownloads(path, fileName, mimeType, subDir)
                        result.success(mapOf("success" to true, "path" to savedPath))
                    } catch (e: Exception) {
                        result.success(mapOf("success" to false, "error" to (e.message ?: "save failed")))
                    }
                }
                else -> result.notImplemented()
            }
        }
        // On-device yt-dlp bridge: metadata extraction (and its bundled
        // FFmpeg) runs entirely inside the app — no extraction server. The
        // backend is now contacted only for Whisper transcripts.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "nicovid/ytdlp"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "init" -> {
                    Thread {
                        try {
                            YoutubeDL.init(this@MainActivity)
                            FFmpeg.init(this@MainActivity)
                            runOnUiThread {
                                try {
                                    result.success(true)
                                } catch (_: Throwable) {
                                }
                            }
                        } catch (e: Throwable) {
                            // Catch Throwable (not just Exception): an Error
                            // escaping this thread would kill the whole app.
                            runOnUiThread {
                                try {
                                    result.error(
                                        "ytdlp_init_failed",
                                        e.message ?: "yt-dlp initialization failed",
                                        null
                                    )
                                } catch (_: Throwable) {
                                }
                            }
                        }
                    }.start()
                }
                "getInfoJson" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("invalid_args", "url is required", null)
                        return@setMethodCallHandler
                    }
                    Thread {
                        try {
                            val request = YoutubeDLRequest(url)
                            request.addOption("-j")
                            request.addOption("--no-playlist")
                            request.addOption("--no-warnings")
                            val response = YoutubeDL.execute(request)
                            runOnUiThread {
                                try {
                                    result.success(response.out)
                                } catch (_: Throwable) {
                                }
                            }
                        } catch (e: Throwable) {
                            runOnUiThread {
                                try {
                                    result.error(
                                        "ytdlp_failed",
                                        (e.message ?: "yt-dlp failed").take(500),
                                        null
                                    )
                                } catch (_: Throwable) {
                                }
                            }
                        }
                    }.start()
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun saveToDownloads(path: String, fileName: String, mimeType: String, subDir: String): String {
        val source = File(path)
        if (!source.exists()) throw IllegalStateException("source file missing")

        // Save straight into the device's Download folder. An optional subDir
        // is only used when explicitly requested; the app passes an empty one.
        val trimmedSubDir = subDir.trim().trim('/')
        val relativePath = if (trimmedSubDir.isEmpty()) {
            Environment.DIRECTORY_DOWNLOADS
        } else {
            Environment.DIRECTORY_DOWNLOADS + "/" + trimmedSubDir
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, relativePath)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("MediaStore insert returned null")
            resolver.openOutputStream(uri)?.use { out ->
                source.inputStream().use { input -> input.copyTo(out) }
            } ?: throw IllegalStateException("could not open output stream")
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return relativePath + "/" + fileName
        }

        @Suppress("DEPRECATION")
        val downloadsDir =
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        val dir = if (trimmedSubDir.isEmpty()) downloadsDir else File(downloadsDir, trimmedSubDir)
        if (!dir.exists()) dir.mkdirs()
        val target = File(dir, fileName)
        source.copyTo(target, overwrite = true)
        return target.absolutePath
    }
}
