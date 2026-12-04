package com.cartvlab.android

import android.content.ComponentName
import android.os.SystemClock
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import androidx.media3.session.MediaBrowser
import androidx.media3.session.SessionToken
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.cartvlab.android.car.CarMediaService
import com.cartvlab.android.car.TEST_VIDEO_URI
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.util.Collections

/**
 * Connects to the media service the way Android Auto does and checks the cover images the side card
 * would show: live video frames (personal build, lock off) or the speaker icon (public build, which
 * fails closed because the emulator has no GPS speed reading).
 */
@RunWith(AndroidJUnit4::class)
class SideCardInstrumentedTest {
    private val instrumentation = InstrumentationRegistry.getInstrumentation()

    @Test fun sideCardCoverFollowsVideoOrDrivingLock() {
        val context = instrumentation.targetContext
        val covers = Collections.synchronizedList(mutableListOf<Int>())
        var browser: MediaBrowser? = null
        instrumentation.runOnMainSync {
            val future = MediaBrowser.Builder(context, SessionToken(context, ComponentName(context, CarMediaService::class.java))).buildAsync()
            future.addListener({
                val b = future.get()
                browser = b
                b.addListener(object : Player.Listener {
                    override fun onMediaMetadataChanged(metadata: MediaMetadata) {
                        metadata.artworkData?.let { covers += it.contentHashCode() }
                    }
                })
                // Optional "videoUri" argument: lets a test run use another codec if the emulator cannot decode the bundled H.264 clip.
                val uri = InstrumentationRegistry.getArguments().getString("videoUri") ?: TEST_VIDEO_URI
                android.util.Log.i("SideCardTest", "video=$uri")
                b.setMediaItem(MediaItem.Builder().setMediaId(uri).build())
                b.prepare()
                b.play()
            }, { it.run() })
        }
        val deadline = SystemClock.elapsedRealtime() + 7_000
        while (SystemClock.elapsedRealtime() < deadline) SystemClock.sleep(200)
        var playing = false
        instrumentation.runOnMainSync { playing = browser?.isPlaying == true; browser?.release() }
        val distinct = covers.toSet().size
        android.util.Log.i("SideCardTest", "playing=$playing coverUpdates=${covers.size} distinctCovers=$distinct lock=${BuildConfig.DRIVING_LOCK}")
        if (BuildConfig.DRIVING_LOCK) {
            assertTrue("Public build must show the speaker cover, not live frames (distinct=$distinct)", distinct in 1..1)
        } else {
            assertTrue("Expected several live frames in the side card, got $distinct distinct covers", distinct >= 3)
        }
    }
}
