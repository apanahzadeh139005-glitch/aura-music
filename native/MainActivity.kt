package com.aura.aura_music

import android.app.Activity
import android.app.RecoverableSecurityException
import android.content.ContentUris
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Size
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

class MainActivity : AudioServiceActivity() {

    private val executor = Executors.newFixedThreadPool(2)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val deleteRequestCode = 4711
    private var pendingDelete: MethodChannel.Result? = null
    private var pendingDeleteUri: Uri? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aura/media")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "querySongs" -> executor.execute {
                        try {
                            val songs = querySongs()
                            mainHandler.post { result.success(songs) }
                        } catch (e: Exception) {
                            mainHandler.post { result.error("QUERY_FAILED", e.message, null) }
                        }
                    }
                    "artwork" -> {
                        val id = call.argument<Number>("id")?.toLong() ?: 0L
                        val albumId = call.argument<Number>("albumId")?.toLong() ?: 0L
                        val size = call.argument<Number>("size")?.toInt() ?: 200
                        executor.execute {
                            val bytes = loadArtwork(id, albumId, size)
                            mainHandler.post { result.success(bytes) }
                        }
                    }
                    "artFile" -> {
                        val id = call.argument<Number>("id")?.toLong() ?: 0L
                        val albumId = call.argument<Number>("albumId")?.toLong() ?: 0L
                        val size = call.argument<Number>("size")?.toInt() ?: 500
                        executor.execute {
                            val path = saveArtwork(id, albumId, size)
                            mainHandler.post { result.success(path) }
                        }
                    }
                    "details" -> {
                        val uriStr = call.argument<String>("uri")
                        executor.execute {
                            val map = if (uriStr == null) null else queryDetails(Uri.parse(uriStr))
                            mainHandler.post { result.success(map) }
                        }
                    }
                    "share" -> {
                        val uriStr = call.argument<String>("uri")
                        val title = call.argument<String>("title") ?: ""
                        if (uriStr == null) {
                            result.success(false)
                        } else {
                            try {
                                val intent = Intent(Intent.ACTION_SEND).apply {
                                    type = "audio/*"
                                    putExtra(Intent.EXTRA_STREAM, Uri.parse(uriStr))
                                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                }
                                startActivity(Intent.createChooser(intent, title))
                                result.success(true)
                            } catch (e: Exception) {
                                result.success(false)
                            }
                        }
                    }
                    "delete" -> {
                        val uriStr = call.argument<String>("uri")
                        if (uriStr == null) {
                            result.success(false)
                        } else {
                            deleteSong(Uri.parse(uriStr), result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun deleteSong(uri: Uri, result: MethodChannel.Result) {
        try {
            if (Build.VERSION.SDK_INT >= 30) {
                val pi = MediaStore.createDeleteRequest(contentResolver, listOf(uri))
                pendingDelete = result
                pendingDeleteUri = null
                startIntentSenderForResult(pi.intentSender, deleteRequestCode, null, 0, 0, 0)
            } else {
                try {
                    val n = contentResolver.delete(uri, null, null)
                    result.success(n > 0)
                } catch (e: SecurityException) {
                    if (Build.VERSION.SDK_INT >= 29 && e is RecoverableSecurityException) {
                        pendingDelete = result
                        pendingDeleteUri = uri
                        startIntentSenderForResult(
                            e.userAction.actionIntent.intentSender,
                            deleteRequestCode, null, 0, 0, 0
                        )
                    } else {
                        result.success(false)
                    }
                }
            }
        } catch (e: Exception) {
            pendingDelete = null
            pendingDeleteUri = null
            result.success(false)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == deleteRequestCode) {
            val r = pendingDelete
            val uri = pendingDeleteUri
            pendingDelete = null
            pendingDeleteUri = null
            if (resultCode != Activity.RESULT_OK) {
                r?.success(false)
            } else if (Build.VERSION.SDK_INT < 30 && uri != null) {
                try {
                    val n = contentResolver.delete(uri, null, null)
                    r?.success(n > 0)
                } catch (e: Exception) {
                    r?.success(false)
                }
            } else {
                r?.success(true)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun querySongs(): List<Map<String, Any?>> {
        val songs = ArrayList<Map<String, Any?>>()
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.IS_RINGTONE,
            MediaStore.Audio.Media.IS_NOTIFICATION,
            MediaStore.Audio.Media.IS_ALARM
        )

        contentResolver.query(collection, projection, null, null, null)?.use { c ->
            val idCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val titleCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val durCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val albumIdCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val ringCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.IS_RINGTONE)
            val notifCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.IS_NOTIFICATION)
            val alarmCol = c.getColumnIndexOrThrow(MediaStore.Audio.Media.IS_ALARM)

            while (c.moveToNext()) {
                val duration = c.getLong(durCol)
                if (duration < 30000) continue
                if (c.getInt(ringCol) == 1 || c.getInt(notifCol) == 1 || c.getInt(alarmCol) == 1) continue

                val id = c.getLong(idCol)
                val uri = ContentUris.withAppendedId(collection, id)
                val song = HashMap<String, Any?>()
                song["id"] = id
                song["title"] = c.getString(titleCol)
                song["artist"] = c.getString(artistCol)
                song["album"] = c.getString(albumCol)
                song["durationMs"] = duration
                song["albumId"] = c.getLong(albumIdCol)
                song["uri"] = uri.toString()
                songs.add(song)
            }
        }

        songs.sortBy { ((it["title"] as String?) ?: "").lowercase() }
        return songs
    }

    private fun queryDetails(uri: Uri): Map<String, Any?>? {
        return try {
            val projection = arrayOf(
                MediaStore.Audio.Media.DISPLAY_NAME,
                MediaStore.Audio.Media.SIZE,
                MediaStore.Audio.Media.MIME_TYPE,
                MediaStore.Audio.Media.DATA,
                MediaStore.Audio.Media.DATE_ADDED
            )
            contentResolver.query(uri, projection, null, null, null)?.use { c ->
                if (c.moveToFirst()) {
                    mapOf<String, Any?>(
                        "name" to c.getString(0),
                        "size" to c.getLong(1),
                        "mime" to c.getString(2),
                        "path" to c.getString(3),
                        "added" to c.getLong(4)
                    )
                } else {
                    null
                }
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun loadArtwork(id: Long, albumId: Long, size: Int): ByteArray? {
        return try {
            val bitmap: Bitmap? = if (Build.VERSION.SDK_INT >= 29) {
                val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
                contentResolver.loadThumbnail(uri, Size(size, size), null)
            } else {
                val uri = ContentUris.withAppendedId(Uri.parse("content://media/external/audio/albumart"), albumId)
                contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it) }
            }
            if (bitmap == null) {
                null
            } else {
                val out = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.JPEG, 90, out)
                out.toByteArray()
            }
        } catch (e: Exception) {
            null
        }
    }

    /// ذخیره عکس آهنگ توی یه فایل برای نوتیفیکیشن
    private fun saveArtwork(id: Long, albumId: Long, size: Int): String? {
        return try {
            val dir = File(cacheDir, "art")
            if (!dir.exists()) dir.mkdirs()
            val file = File(dir, "${id}_$size.jpg")
            if (file.exists() && file.length() > 0) {
                file.absolutePath
            } else {
                val bytes = loadArtwork(id, albumId, size)
                if (bytes == null) {
                    null
                } else {
                    file.writeBytes(bytes)
                    file.absolutePath
                }
            }
        } catch (e: Exception) {
            null
        }
    }
}