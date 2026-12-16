package io.bsoft.bmusic.android

import android.content.ContentUris
import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Size
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

private const val SCAN_TIMEOUT_SECONDS = 5L

/** Songs, covers and files in MediaStore. Everything here blocks; call it off the main thread. */
internal class SongStore(private val context: Context) {

    fun querySongs(): List<Map<String, Any>> {
        val collection = if (Build.VERSION.SDK_INT >= 29) {
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }
        val columns = buildList {
            add(MediaStore.Audio.Media._ID)
            add(MediaStore.Audio.Media.DISPLAY_NAME)
            add(MediaStore.Audio.Media.TITLE)
            add(MediaStore.Audio.Media.ARTIST)
            add(MediaStore.Audio.Media.ALBUM)
            add(MediaStore.Audio.Media.DURATION)
            add(MediaStore.Audio.Media.ALBUM_ID)
            add(MediaStore.Audio.Media.ARTIST_ID)
            add(MediaStore.Audio.Media.TRACK)
            add(MediaStore.Audio.Media.DATE_ADDED)
            // Deprecated for opening files, but still filled in; folders and M3U files need it.
            add(MediaStore.Audio.Media.DATA)
            if (Build.VERSION.SDK_INT >= 30) add(MediaStore.Audio.Media.ALBUM_ARTIST)
        }.toTypedArray()
        val songs = ArrayList<Map<String, Any>>()
        context.contentResolver.query(
            collection, columns, "${MediaStore.Audio.Media.IS_MUSIC} != 0", null, "${MediaStore.Audio.Media.TITLE} ASC"
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val displayName = cursor.getString(1) ?: "Unknown Name"
                songs += mapOf(
                    "id" to cursor.getLong(0),
                    "displayName" to displayName,
                    "title" to (cursor.getString(2)?.takeIf { it.isNotBlank() } ?: displayName),
                    "artist" to (cursor.getString(3) ?: MediaStore.UNKNOWN_STRING),
                    "album" to (cursor.getString(4) ?: MediaStore.UNKNOWN_STRING),
                    "duration" to cursor.getLong(5),
                    "albumId" to cursor.getLong(6),
                    "artistId" to cursor.getLong(7),
                    "track" to cursor.getInt(8),
                    "dateAdded" to cursor.getLong(9),
                    "path" to cursor.getString(10).orEmpty(),
                    "albumArtist" to (if (cursor.columnCount > 11) cursor.getString(11).orEmpty() else ""),
                )
            }
        }
        return songs
    }

    /** The cover of a song, or of a file opened from elsewhere when [uri] is given. */
    fun loadArtwork(id: Long, uri: String?, size: Int): ByteArray? {
        if (uri == null && Build.VERSION.SDK_INT >= 29) {
            val bitmap = try {
                context.contentResolver.loadThumbnail(songUri(id), Size(size, size), null)
            } catch (_: IOException) {
                return null // No cover.
            }
            return ByteArrayOutputStream().use { out ->
                bitmap.compress(Bitmap.CompressFormat.JPEG, 90, out)
                bitmap.recycle()
                out.toByteArray()
            }
        }
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(context, uri?.let(Uri::parse) ?: songUri(id))
            retriever.embeddedPicture
        } finally {
            retriever.release()
        }
    }

    /**
     * Writes the file at [path] over a song, once the user has allowed it. If that fails
     * half-way, the song's old content is put back.
     */
    fun replaceFile(id: Long, songPath: String, path: String) {
        val uri = songUri(id)
        val backup = File(context.cacheDir, "tag_backup")
        try {
            context.contentResolver.openInputStream(uri).use { input ->
                backup.outputStream().use { checkNotNull(input).copyTo(it) }
            }
            try {
                copyTo(uri, File(path))
            } catch (error: Exception) {
                runCatching { copyTo(uri, backup) }
                throw error
            }
        } finally {
            backup.delete()
        }
        // Wait until MediaStore has read the new tags, so the library shows them at once.
        val scanned = CountDownLatch(1)
        MediaScannerConnection.scanFile(context, arrayOf(songPath), null) { _, _ -> scanned.countDown() }
        scanned.await(SCAN_TIMEOUT_SECONDS, TimeUnit.SECONDS)
    }

    private fun copyTo(uri: Uri, source: File) {
        // "wt" also cuts the file, so a shorter one leaves no old bytes at the end.
        context.contentResolver.openOutputStream(uri, "wt").use { output ->
            source.inputStream().use { it.copyTo(checkNotNull(output)) }
        }
    }

    companion object {
        fun songUri(id: Long): Uri =
            ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
    }
}
