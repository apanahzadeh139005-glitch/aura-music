package com.aura.aura_music

import android.content.ContentUris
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
import java.util.concurrent.Executors

class MainActivity : AudioServiceActivity() {

    private val executor = Executors.newFixedThreadPool(2)
    private val mainHandler = Handler(Looper.getMainLooper())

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
                    else -> result.notImplemented()
                }
            }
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
}