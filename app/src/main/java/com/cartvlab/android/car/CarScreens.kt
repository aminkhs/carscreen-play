package com.cartvlab.android.car

import android.text.SpannableString
import android.text.Spanned
import androidx.annotation.DrawableRes
import androidx.car.app.CarContext
import androidx.car.app.CarToast
import androidx.car.app.Screen
import androidx.car.app.constraints.ConstraintManager
import androidx.car.app.model.*
import androidx.car.app.navigation.model.NavigationTemplate
import androidx.core.graphics.drawable.IconCompat
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.lifecycleScope
import com.cartvlab.android.R
import com.cartvlab.browser.BrowserUrlPolicy
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

// KHS / Binusha CarColor tokens for Android Auto templates
private val KHS_LIME = CarColor.createCustom(0xFF9AC91A.toInt(), 0xFFD4FA56.toInt())
private val KHS_MINT = CarColor.createCustom(0xFF216B43.toInt(), 0xFFC9EDCF.toInt())

private fun CarContext.icon(@DrawableRes id: Int) = CarIcon.Builder(IconCompat.createWithResource(this, id)).build()
private fun action(title: String, onClick: () -> Unit) = Action.Builder().setTitle(title).setOnClickListener(onClick).build()

private fun coloredText(text: String, color: CarColor): CharSequence =
    SpannableString(text).apply { setSpan(ForegroundCarColorSpan.create(color), 0, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE) }

/** Takes a car-screen screenshot after [delayMs] (lets a list screen close first) and reports the result. */
private fun Screen.carScreenshot(c: CarController, delayMs: Long = 0) {
    val app = carContext
    lifecycleScope.launch {
        if (delayMs > 0) kotlinx.coroutines.delay(delayMs)
        val uri = c.renderer.screenshot()
        CarToast.makeText(app, if (uri != null) "Screenshot saved to gallery" else "Screenshot failed – open a video or page first",
            CarToast.LENGTH_SHORT).show()
    }
}
private fun Screen.listenWhileAlive(controller: CarController) {
    val l: () -> Unit = { invalidate() }
    lifecycle.addObserver(object : DefaultLifecycleObserver {
        override fun onCreate(owner: LifecycleOwner) { controller.addListener(l) }
        override fun onDestroy(owner: LifecycleOwner) { controller.removeListener(l) }
    })
}

/** Root screen: the car display shows the video player / browser, with controls in the action strips. */
class MainCarScreen(carContext: CarContext, private val c: CarController) : Screen(carContext) {
    init { listenWhileAlive(c) }

    private fun iconAction(@DrawableRes id: Int, onClick: () -> Unit) =
        Action.Builder().setIcon(carContext.icon(id)).setOnClickListener(onClick).build()

    override fun onGetTemplate(): Template {
        // Collapsed: only a small arrow remains, freeing the right side of the screen. Tap it to bring the buttons back.
        if (c.display.buttonsHidden) {
            return NavigationTemplate.Builder()
                .setActionStrip(ActionStrip.Builder()
                    .addAction(iconAction(R.drawable.ic_car_chevron_left) { c.updateDisplay { it.copy(buttonsHidden = false) } })
                    .build())
                .build()
        }
        // Navigation template allows at most 4 buttons in each strip.
        val strip = ActionStrip.Builder()
            .addAction(iconAction(R.drawable.ic_car_chevron_right) { c.updateDisplay { it.copy(buttonsHidden = true) } })
            .addAction(action("Menu") { screenManager.push(MenuScreen(carContext, c)) })
        val map = ActionStrip.Builder().addAction(Action.PAN)
        when (c.mode) {
            CarMode.HOME -> {
                strip.addAction(action("Videos") { screenManager.push(VideoLibraryScreen(carContext, c)) })
                strip.addAction(action("YouTube") { c.showBrowser(BrowserUrlPolicy.YOUTUBE) })
            }
            CarMode.VIDEO -> {
                val p = c.video
                strip.addAction(action(if (p.player.isPlaying) "Pause" else "Play") {
                    p.toggle() // audio stays available; the speed lock only hides the picture
                })
                // Shows the current picture mode; tap to switch Full size → Cropped → Stretched.
                strip.addAction(action(c.display.fit.label) { c.updateDisplay { it.copy(fit = CarFit.entries.after(it.fit)) } })
                map.addAction(iconAction(R.drawable.ic_car_rewind) { p.seekBy(-10_000) })
                map.addAction(iconAction(R.drawable.ic_car_forward_15) { p.seekBy(15_000) })
                map.addAction(iconAction(R.drawable.ic_car_camera) { carScreenshot(c) })
            }
            CarMode.BROWSER -> {
                val b = c.browser
                strip.addAction(action("Back") { b.back() })
                strip.addAction(action("+15s") {
                    b.seekMedia(15.0) { ok ->
                        if (!ok) CarToast.makeText(carContext, "No video playing on this page", CarToast.LENGTH_SHORT).show()
                    }
                })
                map.addAction(iconAction(R.drawable.ic_car_keyboard) { screenManager.push(InputScreen(carContext, c, InputKind.TYPE)) })
                map.addAction(iconAction(R.drawable.ic_car_zoom_in) { b.zoom(1.25f) })
                map.addAction(iconAction(R.drawable.ic_car_reload) { b.reload() })
            }
        }
        return NavigationTemplate.Builder()
            .setActionStrip(strip.build())
            .setMapActionStrip(map.build())
            .setPanModeListener { }
            .build()
    }
}

/** KHS-styled categorized car menu with pastel/lime squircle badges and clear sections. */
class MenuScreen(carContext: CarContext, private val c: CarController) : Screen(carContext) {
    init { listenWhileAlive(c) }

    private fun khsRow(
        title: String,
        subtitle: CharSequence? = null,
        @DrawableRes iconRes: Int,
        onClick: () -> Unit
    ) = Row.Builder()
        .setTitle(title)
        .setImage(carContext.icon(iconRes), Row.IMAGE_TYPE_ICON)
        .apply { if (subtitle != null) addText(subtitle) }
        .setOnClickListener(onClick)
        .build()

    override fun onGetTemplate(): Template {
        val watchSection = ItemList.Builder()
            .addItem(khsRow("YouTube", coloredText("Signed in with phone session · +15s ready", KHS_LIME), R.drawable.ic_khs_car_youtube) {
                c.showBrowser(BrowserUrlPolicy.YOUTUBE); screenManager.popToRoot()
            })
            .addItem(khsRow("Phone videos", "Gallery, Downloads, camera", R.drawable.ic_khs_car_videos) {
                screenManager.push(VideoLibraryScreen(carContext, c))
            })
            .addItem(khsRow("Search YouTube", "Type with the car keyboard (Persian supported)", R.drawable.ic_khs_car_search) {
                screenManager.push(InputScreen(carContext, c, InputKind.YOUTUBE))
            })
            .addItem(khsRow("App playlist", "Videos opened in Watch Videos on the phone", R.drawable.ic_khs_car_playlist) {
                lifecycleScope.launch {
                    val items = c.phonePlaylist()
                    if (items.isEmpty()) CarToast.makeText(carContext, "Open videos in the phone app first", CarToast.LENGTH_LONG).show()
                    else { c.playVideos(items); screenManager.popToRoot() }
                }
            })
            .build()

        val webBuilder = ItemList.Builder()
        if (c.mode == CarMode.BROWSER || c.mode == CarMode.VIDEO) {
            webBuilder.addItem(khsRow("Skip forward +15s", coloredText("Jump 15 seconds ahead in YouTube or video", KHS_LIME), R.drawable.ic_khs_car_forward15) {
                if (c.mode == CarMode.BROWSER) c.browser.seekMedia(15.0) else c.video.seekBy(15_000)
                screenManager.popToRoot()
            })
        }
        webBuilder
            .addItem(khsRow("Web browser", "Open any website or search", R.drawable.ic_khs_car_browser) {
                screenManager.push(InputScreen(carContext, c, InputKind.WEB))
            })
            .addItem(khsRow("Play video URL", "MP4, MKV or HLS (.m3u8) stream", R.drawable.ic_khs_car_link) {
                screenManager.push(InputScreen(carContext, c, InputKind.VIDEO_URL))
            })
            .addItem(khsRow(
                if (c.mode == CarMode.BROWSER && c.browser.desktop) "Switch to mobile site" else "Switch to desktop site",
                "Toggle desktop / mobile web layout",
                R.drawable.ic_khs_car_desktop
            ) {
                c.showBrowser(); c.browser.setDesktopMode(!c.browser.desktop); screenManager.popToRoot()
            })
            .addItem(khsRow("Zoom out", "Reduce browser page zoom", R.drawable.ic_khs_car_browser) {
                c.showBrowser(); c.browser.zoom(0.8f); screenManager.popToRoot()
            })

        val displaySummary = coloredText("${c.display.layout.label} · ${c.display.fit.label} · Side card ${CarDisplay.cardLabel(c.display.cardFps)}", KHS_MINT)
        val toolsSection = ItemList.Builder()
            .addItem(khsRow("Display settings", displaySummary, R.drawable.ic_khs_car_display) {
                screenManager.push(DisplaySettingsScreen(carContext, c))
            })
            .addItem(khsRow("Screenshot", "Save the car screen to phone gallery", R.drawable.ic_khs_car_camera) {
                // Run on the main screen (it stays alive) after the menu closes and the car surface is visible again.
                screenManager.popToRoot()
                screenManager.top.carScreenshot(c, 900)
            })
            .addItem(khsRow("Test video", "Bundled clip to check picture & sound", R.drawable.ic_khs_car_test) {
                c.playVideos(listOf(CarVideo("asset:///test-pattern.mp4", "Test pattern"))); screenManager.popToRoot()
            })
            .addItem(khsRow("Close video / browser", "Return to KHS car home surface", R.drawable.ic_khs_car_close) {
                c.showHome(); screenManager.popToRoot()
            })
            .build()

        return ListTemplate.Builder()
            .setTitle(carContext.applicationInfo.loadLabel(carContext.packageManager).toString())
            .setHeaderAction(Action.BACK)
            .addSectionedList(SectionedItemList.create(watchSection, "Watch & YouTube"))
            .addSectionedList(SectionedItemList.create(webBuilder.build(), "Browser & Controls"))
            .addSectionedList(SectionedItemList.create(toolsSection, "Car Display & Tools"))
            .build()
    }
}

/** Car-side display settings styled with KHS pastel/lime category icons and clean sections. */
class DisplaySettingsScreen(carContext: CarContext, private val c: CarController) : Screen(carContext) {
    init { listenWhileAlive(c) }

    private fun khsRow(title: String, text: CharSequence, @DrawableRes iconRes: Int, onClick: () -> Unit) =
        Row.Builder()
            .setTitle(title)
            .addText(text)
            .setImage(carContext.icon(iconRes), Row.IMAGE_TYPE_ICON)
            .setOnClickListener(onClick)
            .build()

    private fun khsToggle(title: String, text: String, @DrawableRes iconRes: Int, checked: Boolean, onChange: (Boolean) -> Unit) =
        Row.Builder()
            .setTitle(title)
            .addText(text)
            .setImage(carContext.icon(iconRes), Row.IMAGE_TYPE_ICON)
            .setToggle(Toggle.Builder { onChange(it) }.setChecked(checked).build())
            .build()

    override fun onGetTemplate(): Template {
        val d = c.display
        val side = d.layout != CarLayout.FULL
        val layoutSection = ItemList.Builder()
            .addItem(khsRow("Video position: ${d.layout.label}", coloredText("Tap to switch: Full screen → Right → Left", KHS_MINT), R.drawable.ic_khs_car_display) {
                c.updateDisplay { it.copy(layout = CarLayout.entries.after(it.layout)) }
            })
            .addItem(khsRow("Video width: ${d.panelPercent}%", if (side) "Share of the car screen used by the video" else "Applies in Right / Left split layout", R.drawable.ic_khs_car_desktop) {
                c.updateDisplay { it.copy(panelPercent = CarDisplay.PANEL_SIZES.after(it.panelPercent.takeIf { p -> p in CarDisplay.PANEL_SIZES } ?: 50)) }
            })
            .addItem(khsRow("Picture fit: ${d.fit.label}", coloredText(d.fit.hint, KHS_LIME), R.drawable.ic_khs_car_test) {
                c.updateDisplay { it.copy(fit = CarFit.entries.after(it.fit)) }
            })
            .addItem(khsRow("Side card: ${CarDisplay.cardLabel(d.cardFps)}", "Live picture in the card next to Waze / Maps", R.drawable.ic_khs_car_sidecard) {
                c.updateDisplay { it.copy(cardFps = CarDisplay.CARD_RATES.after(it.cardFps)) }
            })
            .build()

        val controlsSection = ItemList.Builder()
            .addItem(khsToggle("Browser on the other side", "Show a website (e.g. Google Maps) next to the video", R.drawable.ic_khs_car_browser, d.browserBeside) { on ->
                c.updateDisplay { it.copy(browserBeside = on) }
            })
            .addItem(khsToggle("Hide top buttons", "Frees the right side; tap the ‹ arrow to bring them back", R.drawable.ic_khs_car_close, d.buttonsHidden) { on ->
                c.updateDisplay { it.copy(buttonsHidden = on) }
            })
            .addItem(
                if (com.cartvlab.android.BuildConfig.DRIVING_LOCK)
                    Row.Builder()
                        .setTitle("Driving lock: always on")
                        .addText("Audio-only above 30 km/h (GPS)")
                        .setImage(carContext.icon(R.drawable.ic_khs_car_lock), Row.IMAGE_TYPE_ICON)
                        .build()
                else khsToggle("Driving lock", "Audio-only above 30 km/h (GPS)", R.drawable.ic_khs_car_lock, d.safetyLock) { on ->
                    c.updateDisplay { it.copy(safetyLock = on) }
                }
            )
            .build()

        return ListTemplate.Builder()
            .setTitle("Car screen display")
            .setHeaderAction(Action.BACK)
            .addSectionedList(SectionedItemList.create(layoutSection, "Layout & Side Card"))
            .addSectionedList(SectionedItemList.create(controlsSection, "Controls & Safety"))
            .build()
    }
}

class VideoLibraryScreen(carContext: CarContext, private val c: CarController) : Screen(carContext) {
    private var videos: List<CarVideo>? = null

    override fun onGetTemplate(): Template {
        if (!c.hasVideoPermission()) {
            return MessageTemplate.Builder("Allow this app to read the videos on your phone.")
                .setTitle("Phone videos").setHeaderAction(Action.BACK)
                .setIcon(carContext.icon(R.drawable.ic_khs_car_videos))
                .addAction(Action.Builder().setTitle("Allow").setFlags(Action.FLAG_PRIMARY).setOnClickListener {
                    carContext.requestPermissions(listOf(c.videoPermission)) { _, _ -> videos = null; invalidate() }
                }.build())
                .build()
        }
        val loaded = videos
        val builder = ListTemplate.Builder().setTitle("Phone videos").setHeaderAction(Action.BACK)
        if (loaded == null) {
            val limit = runCatching {
                carContext.getCarService(ConstraintManager::class.java).getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST)
            }.getOrDefault(25)
            lifecycleScope.launch {
                videos = withContext(Dispatchers.IO) { c.phoneVideos(limit) }
                invalidate()
            }
            return builder.setLoading(true).build()
        }
        val list = ItemList.Builder().setNoItemsMessage("No videos found on this phone")
        loaded.forEachIndexed { i, v ->
            list.addItem(
                Row.Builder()
                    .setTitle(v.title)
                    .setImage(carContext.icon(R.drawable.ic_khs_car_videos), Row.IMAGE_TYPE_ICON)
                    .setOnClickListener { c.playVideos(loaded, i); screenManager.popToRoot() }
                    .build()
            )
        }
        return builder.setSingleList(list.build()).build()
    }
}

enum class InputKind { WEB, YOUTUBE, VIDEO_URL, TYPE }

/** Car keyboard (available while parked) for URLs, searches and typing into web pages. */
class InputScreen(carContext: CarContext, private val c: CarController, private val kind: InputKind) : Screen(carContext) {
    private fun submit(text: String) {
        val value = text.trim()
        when (kind) {
            InputKind.WEB -> if (value.isNotEmpty()) c.showBrowser(value)
            InputKind.YOUTUBE -> if (value.isNotEmpty()) { c.showBrowser(); c.browser.youtubeSearch(value) }
            InputKind.VIDEO_URL -> if (BrowserUrlPolicy.isWebUrl(value)) c.playVideos(listOf(CarVideo(value, "Network video")))
                else { CarToast.makeText(carContext, "Enter a full http(s):// video link", CarToast.LENGTH_LONG).show(); return }
            InputKind.TYPE -> c.browser.typeText(text, enter = false)
        }
        screenManager.popToRoot()
    }

    override fun onGetTemplate(): Template {
        val hint = when (kind) {
            InputKind.WEB -> "Website or search"
            InputKind.YOUTUBE -> "Search YouTube"
            InputKind.VIDEO_URL -> "https://…/video.mp4"
            InputKind.TYPE -> "Text to type into the page"
        }
        val items = ItemList.Builder()
        fun suggestion(title: String, @DrawableRes iconRes: Int, onClick: () -> Unit) {
            items.addItem(
                Row.Builder()
                    .setTitle(title)
                    .setImage(carContext.icon(iconRes), Row.IMAGE_TYPE_ICON)
                    .setOnClickListener(onClick)
                    .build()
            )
        }
        when (kind) {
            InputKind.WEB -> {
                suggestion("youtube.com", R.drawable.ic_khs_car_youtube) { c.showBrowser(BrowserUrlPolicy.YOUTUBE); screenManager.popToRoot() }
                suggestion("google.com", R.drawable.ic_khs_car_browser) { c.showBrowser("https://www.google.com/"); screenManager.popToRoot() }
                suggestion("Sign in to Google / YouTube", R.drawable.ic_khs_car_search) { c.showBrowser(BrowserUrlPolicy.YOUTUBE_SIGN_IN); screenManager.popToRoot() }
            }
            InputKind.TYPE -> {
                suggestion("Press Enter", R.drawable.ic_khs_car_youtube) { c.browser.pressEnter(); screenManager.popToRoot() }
                suggestion("Clear the field", R.drawable.ic_khs_car_close) { c.browser.clearField(); screenManager.popToRoot() }
            }
            else -> {}
        }
        return SearchTemplate.Builder(object : SearchTemplate.SearchCallback {
            override fun onSearchSubmitted(searchText: String) = submit(searchText)
        }).setHeaderAction(Action.BACK).setSearchHint(hint).setShowKeyboardByDefault(true).setItemList(items.build()).build()
    }
}
