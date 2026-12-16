package io.bsoft.bmusic.android

import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns

/** Describes a music file opened from another app, in the same shape as a library song. */
internal object OpenedFile {
    fun describe(context: Context, uri: Uri): Map<String, Any?> {
        val name = displayName(context, uri)
        val tags = runCatching { readTags(context, uri) }.getOrDefault(emptyMap())
        fun tag(key: Int) = tags[key]?.takeIf { it.isNotBlank() }
        return mapOf(
            // Only MediaStore's own links say which library song they are.
            "id" to (uri.lastPathSegment?.toLongOrNull()?.takeIf { uri.authority == "media" } ?: 0L),
            "uri" to uri.toString(),
            "path" to if (uri.scheme == "file") uri.path.orEmpty() else "",
            "displayName" to name,
            "title" to (tag(MediaMetadataRetriever.METADATA_KEY_TITLE) ?: name.substringBeforeLast('.')),
            "artist" to (tag(MediaMetadataRetriever.METADATA_KEY_ARTIST) ?: MediaStore.UNKNOWN_STRING),
            "album" to tag(MediaMetadataRetriever.METADATA_KEY_ALBUM).orEmpty(),
            "duration" to (tag(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L),
        )
    }

    private fun readTags(context: Context, uri: Uri): Map<Int, String?> {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(context, uri)
            listOf(
                MediaMetadataRetriever.METADATA_KEY_TITLE,
                MediaMetadataRetriever.METADATA_KEY_ARTIST,
                MediaMetadataRetriever.METADATA_KEY_ALBUM,
                MediaMetadataRetriever.METADATA_KEY_DURATION,
            ).associateWith { retriever.extractMetadata(it) }
        } finally {
            retriever.release()
        }
    }

    private fun displayName(context: Context, uri: Uri): String =
        runCatching {
            context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) it.getString(0) else null
            }
        }.getOrNull() ?: uri.lastPathSegment?.substringAfterLast('/') ?: "Audio"
}
