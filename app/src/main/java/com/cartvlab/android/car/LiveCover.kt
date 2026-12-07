@file:androidx.annotation.OptIn(androidx.media3.common.util.UnstableApi::class)
package com.cartvlab.android.car

import android.app.Presentation
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.WindowManager
import android.widget.FrameLayout
import androidx.core.content.ContextCompat
import androidx.media3.common.ForwardingPlayer
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.ui.AspectRatioFrameLayout
import androidx.media3.ui.PlayerView
import com.cartvlab.android.R
import java.io.ByteArrayOutputStream
import java.util.concurrent.CopyOnWriteArraySet

/**
 * Player given to the Android Auto media session. It reports the latest video frame as the cover art,
 * so the music-style card that Android Auto shows next to Waze / Google Maps shows a live picture.
 */
class LiveCoverPlayer(player: Player) : ForwardingPlayer(player) {
    private val outerListeners = CopyOnWriteArraySet<Player.Listener>()
    private var cover: ByteArray? = null

    override fun addListener(listener: Player.Listener) { super.addListener(listener); outerListeners += listener }
    override fun removeListener(listener: Player.Listener) { super.removeListener(listener); outerListeners -= listener }

    override fun getMediaMetadata(): MediaMetadata {
        val base = super.getMediaMetadata()
        val image = cover ?: return base
        return base.buildUpon().setArtworkUri(null).setArtworkData(image, MediaMetadata.PICTURE_TYPE_FRONT_COVER).build()
    }

    /** Replaces the cover (null = back to the video's own still cover) and tells the session. Main thread. */
    fun setCover(jpeg: ByteArray?) {
        if (jpeg === cover) return // same image (or both null): nothing to send
        cover = jpeg
        val metadata = mediaMetadata
        outerListeners.forEach { it.onMediaMetadataChanged(metadata) }
    }
}

/**
 * Renders the shared player into a small hidden screen (virtual display backed by an ImageReader)
 * and turns its frames into JPEG cover images at a limited rate. Only used while the full car screen
 * is not showing the video (for example while Waze or Google Maps is open).
 */
class LiveCover(private val context: Context, private val onFrame: (ByteArray) -> Unit) {
    private val main = Handler(Looper.getMainLooper())
    private val worker = HandlerThread("live-cover").apply { start() }
    private val workerHandler = Handler(worker.looper)
    private var reader: ImageReader? = null
    private var display: VirtualDisplay? = null
    private var presentation: Presentation? = null
    private var view: PlayerView? = null
    private val readerLock = Any()
    @Volatile private var intervalMs = 500L
    @Volatile private var lastFrameAt = 0L
    @Volatile private var running = false

    /** Frames per second sent to the card; 0 stops the live picture. */
    fun setRate(fps: Int) {
        if (fps <= 0) { stop(); return }
        intervalMs = 1000L / fps
        start()
    }

    private fun start() {
        if (running) return
        running = true
        try {
            val r = ImageReader.newInstance(WIDTH, HEIGHT, PixelFormat.RGBA_8888, 2)
            r.setOnImageAvailableListener({ onImage(it) }, workerHandler)
            reader = r
            val dm = context.getSystemService(DisplayManager::class.java)
            val vd = dm.createVirtualDisplay("CarScreenCover", WIDTH, HEIGHT, 160, r.surface,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_PRESENTATION or DisplayManager.VIRTUAL_DISPLAY_FLAG_OWN_CONTENT_ONLY)
            display = vd
            val p = Presentation(context, vd.display)
            p.window?.setFlags(WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED, WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED)
            val pv = PlayerView(p.context).apply {
                useController = false
                resizeMode = AspectRatioFrameLayout.RESIZE_MODE_FIT
                setShutterBackgroundColor(Color.BLACK)
                setBackgroundColor(Color.BLACK)
            }
            p.setContentView(FrameLayout(p.context).apply { setBackgroundColor(Color.BLACK); addView(pv, FrameLayout.LayoutParams(-1, -1)) })
            p.setCancelable(false)
            p.show()
            presentation = p
            view = pv
            SharedPlayer.claimVideo(pv, SharedPlayer.PRIORITY_COVER)
        } catch (e: Exception) {
            Log.w(TAG, "Live cover unavailable", e)
            stop()
        }
    }

    fun stop() {
        if (!running && reader == null) return
        running = false
        view?.let { SharedPlayer.releaseVideo(it) }
        view = null
        runCatching { presentation?.dismiss() }
        presentation = null
        display?.release()
        display = null
        synchronized(readerLock) {
            runCatching { reader?.close() }
            reader = null
        }
    }

    fun release() {
        stop()
        worker.quitSafely()
    }

    private fun onImage(r: ImageReader) {
        synchronized(readerLock) {
            if (!running || reader !== r) return
            val image = runCatching { r.acquireLatestImage() }.getOrNull() ?: return
            try {
                val now = SystemClock.elapsedRealtime()
                if (!running || SharedPlayer.carScreenShowsVideo || now - lastFrameAt < intervalMs) return
                lastFrameAt = now
                val plane = image.planes[0]
                val rowPixels = plane.rowStride / plane.pixelStride
                val padded = Bitmap.createBitmap(rowPixels, HEIGHT, Bitmap.Config.ARGB_8888)
                padded.copyPixelsFromBuffer(plane.buffer)
                val frame = if (rowPixels == WIDTH) padded else Bitmap.createBitmap(padded, 0, 0, WIDTH, HEIGHT).also { padded.recycle() }
                val jpeg = ByteArrayOutputStream().use { out -> frame.compress(Bitmap.CompressFormat.JPEG, 70, out); out.toByteArray() }
                frame.recycle()
                main.post { if (running) onFrame(jpeg) }
            } catch (e: Exception) {
                Log.w(TAG, "Frame skipped", e)
            } finally {
                image.close()
            }
        }
    }

    companion object {
        private const val TAG = "LiveCover"
        const val WIDTH = 480
        const val HEIGHT = 270

        /** Cover shown while the driving lock hides the picture: a speaker icon on black. */
        fun audioOnlyCover(context: Context): ByteArray? = runCatching {
            val bitmap = Bitmap.createBitmap(WIDTH, HEIGHT, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            canvas.drawColor(Color.rgb(22, 23, 21))
            val icon = ContextCompat.getDrawable(context, R.drawable.ic_car_audio_large) ?: return@runCatching null
            val size = HEIGHT / 2
            icon.setBounds((WIDTH - size) / 2, (HEIGHT - size) / 2, (WIDTH + size) / 2, (HEIGHT + size) / 2)
            icon.draw(canvas)
            ByteArrayOutputStream().use { out -> bitmap.compress(Bitmap.CompressFormat.JPEG, 80, out); bitmap.recycle(); out.toByteArray() }
        }.getOrNull()
    }
}
