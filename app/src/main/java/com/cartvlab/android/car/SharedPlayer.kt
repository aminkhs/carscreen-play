@file:androidx.annotation.OptIn(androidx.media3.common.util.UnstableApi::class)
package com.cartvlab.android.car

import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlayer
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream

/**
 * One ExoPlayer for the whole process, shared by the car screen (video) and the media service
 * (Android Auto media card next to the map). Switching between the two never interrupts playback.
 */
object SharedPlayer {
    private var instance: ExoPlayer? = null
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val thumbnailCache = android.util.LruCache<String, ByteArray>(24)
    private val pendingThumbnails = mutableSetOf<String>()

    fun get(context: Context): ExoPlayer = instance ?: build(context.applicationContext).also { instance = it }

    // ---- Which view shows the picture ---------------------------------------------------------
    // A player draws to one surface at a time. The full car screen wins over the hidden side-card copy;
    // among equal priorities, the latest claim wins. Releasing hands the picture back to the next one.

    const val PRIORITY_COVER = 0
    const val PRIORITY_CAR_SCREEN = 1
    private class Owner(val view: androidx.media3.ui.PlayerView, val priority: Int)
    private val owners = mutableListOf<Owner>()

    fun claimVideo(view: androidx.media3.ui.PlayerView, priority: Int) {
        owners.removeAll { it.view === view }
        owners += Owner(view, priority)
        assignVideo()
    }

    fun releaseVideo(view: androidx.media3.ui.PlayerView) {
        owners.removeAll { it.view === view }
        view.player = null
        assignVideo()
    }

    /** True while the full car screen shows the video (then the side card gets no live frames). */
    val carScreenShowsVideo: Boolean get() = owners.any { it.priority == PRIORITY_CAR_SCREEN }

    private fun assignVideo() {
        val player = instance ?: return
        val active = owners.lastOrNull { o -> o.priority == owners.maxOf { it.priority } }
        owners.filter { it !== active }.forEach { if (it.view.player != null) it.view.player = null }
        if (active != null && active.view.player !== player) active.view.player = player
    }

    private fun build(context: Context) =
        ExoPlayer.Builder(context, DefaultRenderersFactory(context).setEnableDecoderFallback(true)).build().apply {
            setAudioAttributes(AudioAttributes.Builder().setUsage(C.USAGE_MEDIA).setContentType(C.AUDIO_CONTENT_TYPE_MOVIE).build(), true)
            setHandleAudioBecomingNoisy(true)
            addListener(object : Player.Listener {
                override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
                    mediaItem?.let { addThumbnail(context, this@apply, it) }
                }
            })
        }

    /** Adds a video frame as cover art, so the Android Auto media card shows a picture of the current video. */
    private fun addThumbnail(context: Context, player: ExoPlayer, item: MediaItem) {
        val uri = item.localConfiguration?.uri ?: return
        if (item.mediaMetadata.artworkData != null) return
        val cacheKey = item.mediaId + "|" + uri
        val cached = thumbnailCache.get(cacheKey)
        if (cached != null) {
            applyCover(player, uri, cached)
            return
        }
        if (!pendingThumbnails.add(cacheKey)) return
        scope.launch {
            try {
                val jpeg = withContext(Dispatchers.IO) { frame(context, uri) } ?: return@launch
                thumbnailCache.put(cacheKey, jpeg)
                applyCover(player, uri, jpeg)
            } finally {
                pendingThumbnails.remove(cacheKey)
            }
        }
    }

    private fun applyCover(player: ExoPlayer, uri: Uri, jpeg: ByteArray) {
        val index = (0 until player.mediaItemCount).firstOrNull { player.getMediaItemAt(it).localConfiguration?.uri == uri } ?: return
        val current = player.getMediaItemAt(index)
        // Same URI: Media3 updates the metadata without re-preparing, so playback continues.
        player.replaceMediaItem(index, current.buildUpon().setMediaMetadata(current.mediaMetadata.buildUpon()
            .setArtworkData(jpeg, MediaMetadata.PICTURE_TYPE_FRONT_COVER).build()).build())
    }

    private fun frame(context: Context, uri: Uri): ByteArray? = runCatching {
        val retriever = MediaMetadataRetriever()
        try {
            when (uri.scheme) {
                "asset" -> context.assets.openFd(uri.path.orEmpty().trimStart('/')).use {
                    retriever.setDataSource(it.fileDescriptor, it.startOffset, it.length)
                }
                "http", "https" -> retriever.setDataSource(uri.toString(), emptyMap())
                else -> retriever.setDataSource(context, uri)
            }
            val bitmap = retriever.getScaledFrameAtTime(3_000_000, MediaMetadataRetriever.OPTION_CLOSEST_SYNC, 480, 270)
                ?: return@runCatching null
            ByteArrayOutputStream().use { out ->
                bitmap.compress(Bitmap.CompressFormat.JPEG, 80, out)
                bitmap.recycle()
                out.toByteArray()
            }
        } finally {
            retriever.release()
        }
    }.getOrNull()
}
