@file:androidx.annotation.OptIn(androidx.media3.common.util.UnstableApi::class)
package com.cartvlab.android.car

import android.Manifest
import android.content.ContentResolver
import android.content.ContentUris
import android.content.Context
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import androidx.core.content.ContextCompat
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.session.LibraryResult
import androidx.media3.session.MediaLibraryService
import androidx.media3.session.MediaSession
import com.cartvlab.android.R
import com.google.common.collect.ImmutableList
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import com.google.common.util.concurrent.SettableFuture
import dagger.hilt.android.EntryPointAccessors
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

// ---- Phone video library (shared by the car screen and the media service) ------------------------

fun videoPermission(): String =
    if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_VIDEO else Manifest.permission.READ_EXTERNAL_STORAGE

fun hasVideoPermission(context: Context): Boolean =
    ContextCompat.checkSelfPermission(context, videoPermission()) == PackageManager.PERMISSION_GRANTED

/** Videos on the phone (camera, downloads, etc.), newest first. Empty without permission. */
fun queryPhoneVideos(context: Context, limit: Int): List<CarVideo> {
    if (!hasVideoPermission(context)) return emptyList()
    val uri = MediaStore.Video.Media.EXTERNAL_CONTENT_URI
    val projection = arrayOf(MediaStore.Video.Media._ID, MediaStore.Video.Media.DISPLAY_NAME)
    val result = mutableListOf<CarVideo>()
    runCatching {
        context.contentResolver.query(uri, projection, null, null, "${MediaStore.Video.Media.DATE_ADDED} DESC")?.use { c ->
            val id = c.getColumnIndexOrThrow(MediaStore.Video.Media._ID)
            val name = c.getColumnIndexOrThrow(MediaStore.Video.Media.DISPLAY_NAME)
            while (c.moveToNext() && result.size < limit) {
                result += CarVideo(ContentUris.withAppendedId(uri, c.getLong(id)).toString(), c.getString(name) ?: "Video")
            }
        }
    }
    return result
}

const val TEST_VIDEO_URI = "asset:///test-pattern.mp4"

/**
 * Android Auto media app, like Spotify: its "now playing" card sits in the side panel next to
 * Waze / Google Maps with the video's sound and controls. Android Auto draws that card itself from
 * the cover image, so the live picture is made by replacing the cover with video frames
 * ([LiveCover], a few frames per second, set in Display settings).
 *
 * Driving lock: in the public build (or when turned on in the personal build) the card shows a
 * speaker icon instead of frames above 30 km/h, and also whenever no fresh GPS speed reading is
 * available — the side card is mostly used while navigating, so it fails closed.
 */
class CarMediaService : MediaLibraryService() {
    private var session: MediaLibrarySession? = null
    private lateinit var coverPlayer: LiveCoverPlayer
    private var liveCover: LiveCover? = null
    private var guard: SpeedGuard? = null
    private val scope = kotlinx.coroutines.MainScope()
    private val main = android.os.Handler(android.os.Looper.getMainLooper())
    private var display = CarDisplay()
    private val audioOnlyCover by lazy { LiveCover.audioOnlyCover(this) }
    private val itemListener = object : androidx.media3.common.Player.Listener {
        // New video: drop the old frame so the new video's still cover shows until live frames arrive.
        override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) { if (!locked()) coverPlayer.setCover(null) }
    }
    private val ticker = object : Runnable {
        override fun run() { refresh(); main.postDelayed(this, 2_000) }
    }

    override fun onCreate() {
        super.onCreate()
        val player = SharedPlayer.get(this)
        coverPlayer = LiveCoverPlayer(player)
        player.addListener(itemListener)
        session = MediaLibrarySession.Builder(this, coverPlayer, LibraryCallback(this, scope)).setId("carscreen-play").build()
        liveCover = LiveCover(this) { jpeg -> if (!locked()) coverPlayer.setCover(jpeg) }
        guard = SpeedGuard(this, null) { refresh() }
        scope.launch {
            val store = EntryPointAccessors.fromApplication(applicationContext, CarEntryPoint::class.java).store()
            CarDisplayPrefs.load(store)
            CarDisplayPrefs.state.collect { display = it; refresh() }
        }
        main.post(ticker)
    }

    private fun lockEnforced() = com.cartvlab.android.BuildConfig.DRIVING_LOCK || display.safetyLock

    /** Side card must not show moving pictures: moving above the limit, or speed unknown / stale. */
    private fun locked(): Boolean {
        if (!lockEnforced()) return false
        val g = guard ?: return true
        val age = g.readingAgeMs()
        return g.state != LockState.CLEAR || age == null || age > STALE_READING_MS
    }

    private fun refresh() {
        val g = guard ?: return
        if (lockEnforced()) g.start() else g.stop()
        val cover = liveCover ?: return
        when {
            locked() -> { cover.stop(); coverPlayer.setCover(audioOnlyCover) }
            display.cardFps > 0 -> cover.setRate(display.cardFps)
            else -> { cover.stop(); coverPlayer.setCover(null) }
        }
    }

    override fun onGetSession(controllerInfo: MediaSession.ControllerInfo): MediaLibrarySession? = session

    override fun onDestroy() {
        // The player is shared with the car screen; only the session and the live cover are released here.
        main.removeCallbacksAndMessages(null)
        scope.cancel()
        guard?.stop(); guard = null
        liveCover?.release(); liveCover = null
        SharedPlayer.get(this).removeListener(itemListener)
        session?.release()
        session = null
        super.onDestroy()
    }

    private class LibraryCallback(private val context: Context, private val scope: CoroutineScope) : MediaLibrarySession.Callback {
        private val icon: Uri = Uri.Builder().scheme(ContentResolver.SCHEME_ANDROID_RESOURCE)
            .authority(context.packageName).appendPath(context.resources.getResourceTypeName(R.drawable.ic_car_folder))
            .appendPath(context.resources.getResourceEntryName(R.drawable.ic_car_folder)).build()

        private fun folder(id: String, title: String, subtitle: String) = MediaItem.Builder().setMediaId(id)
            .setMediaMetadata(MediaMetadata.Builder().setTitle(title).setSubtitle(subtitle).setArtworkUri(icon)
                .setIsBrowsable(true).setIsPlayable(false).setMediaType(MediaMetadata.MEDIA_TYPE_FOLDER_VIDEOS).build()).build()

        private fun root() = folder(ROOT, context.applicationInfo.loadLabel(context.packageManager).toString(), "Videos")

        private suspend fun children(parentId: String): List<MediaItem> = when (parentId) {
            ROOT -> listOf(
                folder(VIDEOS, "Phone videos", "Gallery, Downloads, camera"),
                folder(PLAYLIST, "App playlist", "Videos opened in the phone app"),
                CarVideo(TEST_VIDEO_URI, "Test video").toMediaItem()
            )
            VIDEOS -> if (hasVideoPermission(context)) queryPhoneVideos(context, 200).map { it.toMediaItem() }
                else listOf(MediaItem.Builder().setMediaId(NEED_PERMISSION).setMediaMetadata(MediaMetadata.Builder()
                    .setTitle("Allow video access in the phone app").setSubtitle("Android Auto Setup → Allow video library")
                    .setIsBrowsable(false).setIsPlayable(false).build()).build())
            PLAYLIST -> playlist().map { it.toMediaItem() }
            else -> emptyList()
        }

        private suspend fun playlist(): List<CarVideo> = runCatching {
            val store = EntryPointAccessors.fromApplication(context.applicationContext, CarEntryPoint::class.java).store()
            val json = store.read("playlist") ?: "[]"
            val a = org.json.JSONArray(json)
            (0 until a.length()).map { a.getJSONObject(it).let { o -> CarVideo(o.getString("uri"), o.getString("title")) } }
        }.getOrDefault(emptyList())

        override fun onGetLibraryRoot(session: MediaLibrarySession, browser: MediaSession.ControllerInfo,
            params: LibraryParams?): ListenableFuture<LibraryResult<MediaItem>> =
            Futures.immediateFuture(LibraryResult.ofItem(root(), params))

        override fun onGetChildren(session: MediaLibrarySession, browser: MediaSession.ControllerInfo, parentId: String,
            page: Int, pageSize: Int, params: LibraryParams?): ListenableFuture<LibraryResult<ImmutableList<MediaItem>>> {
            val future = SettableFuture.create<LibraryResult<ImmutableList<MediaItem>>>()
            scope.launch(Dispatchers.IO) {
                runCatching {
                    val all = children(parentId)
                    if (parentId != ROOT) lastFolder = all.filter { it.mediaMetadata.isPlayable == true }
                    val from = (page * pageSize).coerceAtMost(all.size)
                    val to = (from + pageSize).coerceAtMost(all.size)
                    LibraryResult.ofItemList(ImmutableList.copyOf(all.subList(from, to)), params)
                }.onSuccess { future.set(it) }
                    .onFailure { future.set(LibraryResult.ofItemList(ImmutableList.of(), params)) }
            }
            return future
        }

        override fun onGetItem(session: MediaLibrarySession, browser: MediaSession.ControllerInfo,
            mediaId: String): ListenableFuture<LibraryResult<MediaItem>> {
            val item = when (mediaId) {
                ROOT -> root()
                VIDEOS -> folder(VIDEOS, "Phone videos", "Gallery, Downloads, camera")
                PLAYLIST -> folder(PLAYLIST, "App playlist", "Videos opened in the phone app")
                else -> lastFolder.firstOrNull { it.mediaId == mediaId } ?: CarVideo(mediaId, "Video").toMediaItem()
            }
            return Futures.immediateFuture(LibraryResult.ofItem(item, null))
        }

        /** Last listed folder, so picking one video queues the rest of that folder after it. */
        @Volatile private var lastFolder: List<MediaItem> = emptyList()

        private fun resolve(item: MediaItem): MediaItem =
            lastFolder.firstOrNull { it.mediaId == item.mediaId } ?: CarVideo(item.mediaId,
                item.mediaMetadata.title?.toString() ?: Uri.parse(item.mediaId).lastPathSegment ?: "Video").toMediaItem()

        /** Android Auto sends items back by id only; the id is the video URI. Folders and hints are not playable. */
        override fun onAddMediaItems(mediaSession: MediaSession, controller: MediaSession.ControllerInfo,
            mediaItems: MutableList<MediaItem>): ListenableFuture<MutableList<MediaItem>> =
            Futures.immediateFuture(mediaItems.filter { it.mediaId !in NOT_PLAYABLE }.map(::resolve).toMutableList())

        override fun onSetMediaItems(mediaSession: MediaSession, controller: MediaSession.ControllerInfo,
            mediaItems: MutableList<MediaItem>, startIndex: Int, startPositionMs: Long
        ): ListenableFuture<MediaSession.MediaItemsWithStartPosition> {
            val single = mediaItems.singleOrNull()
            val folderIndex = single?.let { s -> lastFolder.indexOfFirst { it.mediaId == s.mediaId } } ?: -1
            val result = if (folderIndex >= 0) MediaSession.MediaItemsWithStartPosition(lastFolder, folderIndex, startPositionMs)
                else MediaSession.MediaItemsWithStartPosition(mediaItems.filter { it.mediaId !in NOT_PLAYABLE }.map(::resolve),
                    startIndex.coerceAtLeast(0), startPositionMs)
            return Futures.immediateFuture(result)
        }
    }

    private companion object {
        // Without a speed reading this recent, the side card stays on the speaker icon (driving lock on).
        const val STALE_READING_MS = 15_000L
        const val ROOT = "root"
        const val VIDEOS = "videos"
        const val PLAYLIST = "playlist"
        const val NEED_PERMISSION = "need-permission"
        val NOT_PLAYABLE = setOf(ROOT, VIDEOS, PLAYLIST, NEED_PERMISSION)
    }
}
