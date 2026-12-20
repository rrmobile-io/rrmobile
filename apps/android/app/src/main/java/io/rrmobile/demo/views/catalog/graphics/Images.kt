package io.rrmobile.demo.views.catalog.graphics

import android.content.res.Resources
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.LightingColorFilter
import android.graphics.Matrix
import android.graphics.drawable.Animatable
import android.graphics.drawable.Drawable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import android.widget.ImageView
import android.widget.TextView
import androidx.core.content.ContextCompat
import androidx.core.graphics.drawable.RoundedBitmapDrawableFactory
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.vectordrawable.graphics.drawable.Animatable2Compat
import androidx.vectordrawable.graphics.drawable.AnimatedVectorDrawableCompat
import coil3.SingletonImageLoader
import coil3.request.ErrorResult
import coil3.request.SuccessResult
import coil3.util.CoilUtils
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatGfx06Binding
import io.rrmobile.demo.databinding.ViewsCatGfxBinding
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.views.ui.loadImage
import kotlin.concurrent.thread
import kotlin.random.Random

/** GFX-01 and GFX-02: what a layout cannot say about a bundled picture. */
internal class BundledImages(binding: ViewsCatGfxBinding) : GraphicsPart {

    init {
        val row = binding.gfx01
        // scaleType="matrix" draws the picture through a matrix of the app. This one shows it at
        // 70 percent of the frame's width, turned by 20 degrees around the frame's middle.
        row.gfx01ScaleMatrix.doOnLayout { view ->
            val image = view as ImageView
            val picture = image.drawable ?: return@doOnLayout
            val scale = image.width * 0.7f / picture.intrinsicWidth
            image.imageMatrix = Matrix().apply {
                setScale(scale, scale)
                postTranslate(
                    (image.width - picture.intrinsicWidth * scale) / 2f,
                    (image.height - picture.intrinsicHeight * scale) / 2f,
                )
                postRotate(20f, image.width / 2f, image.height / 2f)
            }
        }
        row.gfx01Alpha255.imageAlpha = 255
        row.gfx01Alpha153.imageAlpha = 153
        row.gfx01Alpha77.imageAlpha = 77
        row.gfx01Gray.colorFilter = ColorMatrixColorFilter(ColorMatrix().apply { setSaturation(0f) })
        row.gfx01Lighting.colorFilter = LightingColorFilter(0xFFB0B0B0.toInt(), 0xFF002040.toInt())

        // The circle of the days before ShapeableImageView: the drawable cuts its own bitmap.
        binding.gfx02.gfx02RoundedBitmap.setImageDrawable(roundPattern(binding.root.resources))
    }

    private fun roundPattern(resources: Resources): Drawable {
        val whole = BitmapFactory.decodeResource(resources, R.drawable.catalog_pattern)
        val side = minOf(whole.width, whole.height)
        val square = Bitmap.createBitmap(whole, (whole.width - side) / 2, (whole.height - side) / 2, side, side)
        return RoundedBitmapDrawableFactory.create(resources, square).apply { isCircular = true }
    }
}

/** GFX-03 to GFX-05: network images and the image the app makes in memory. */
internal class LoadedImages(binding: ViewsCatGfxBinding, state: Bundle?) : GraphicsPart {

    private val row = binding.gfx03
    private val runtime = binding.gfx05
    private val handler = Handler(Looper.getMainLooper())

    // Counts the presses of "Load all five again". A load that belongs to an older press, or to
    // a view that is gone, reports nothing.
    private var attempt = 0
    private var seed = state?.getInt(KEY_SEED) ?: 1

    init {
        // Each picture sits in a box with rounded corners, which cuts it.
        listOf(row.gfx03Success, row.gfx03Loading, row.gfx03Placeholder, row.gfx03Error, row.gfx03Circle, binding.gfx04.gfx04Image)
            .forEach { (it.parent as View).clipToOutline = true }
        row.gfx03Reload.setOnClickListener { loadAll() }
        loadAll()

        val url = DemoImages.url("catalog-token-01")
        binding.gfx04.gfx04Image.loadImage(url)
        binding.gfx04.gfx04Url.text = url

        runtime.gfx05Next.setOnClickListener {
            seed++
            showCode()
        }
        showCode()
    }

    override fun save(state: Bundle) = state.putInt(KEY_SEED, seed)

    override fun destroy() {
        attempt = -1
        handler.removeCallbacksAndMessages(null)
    }

    private fun loadAll() {
        attempt++
        load(row.gfx03Success, row.gfx03SuccessState, "catalog-photo-01")
        load(row.gfx03Loading, row.gfx03LoadingState, "catalog-slow-01", fresh = true) { state ->
            row.gfx03LoadingSpinner.isVisible = state == LOADING
        }
        load(row.gfx03Placeholder, row.gfx03PlaceholderState, "catalog-slow-01", fresh = true) { state ->
            row.gfx03PlaceholderPicture.isVisible = state != SUCCESS
        }
        load(row.gfx03Error, row.gfx03ErrorState, "catalog-missing-01") { state ->
            row.gfx03ErrorMessage.isVisible = state == ERROR
        }
        load(row.gfx03Circle, row.gfx03CircleState, "avatar-01")
    }

    /**
     * Loads the picture in [slot] into [image] and writes each state of the load on [line].
     * loadImage shows nothing of its own while a picture loads or when it fails, so what the
     * row shows in those states are views under and over the picture, which [onState] switches.
     *
     * @param fresh Coil's caches forget the picture first, so it comes from the network again
     */
    private fun load(image: ImageView, line: TextView, slot: String, fresh: Boolean = false, onState: (String) -> Unit = {}) {
        val url = DemoImages.url(slot)
        val mine = attempt
        fun report(state: String) {
            line.text = "State: $state"
            onState(state)
        }
        report(LOADING)
        val start = Runnable {
            if (mine != attempt) return@Runnable
            image.loadImage(url)
            // Coil keeps the result of a view's last load, and has none while the load runs.
            handler.post(object : Runnable {
                override fun run() {
                    if (mine != attempt) return
                    when (CoilUtils.result(image)) {
                        null -> handler.postDelayed(this, 100)
                        is SuccessResult -> report(SUCCESS)
                        is ErrorResult -> report(ERROR)
                    }
                }
            })
        }
        if (!fresh) {
            start.run()
            return
        }
        image.setImageDrawable(null)
        val loader = SingletonImageLoader.get(image.context)
        loader.memoryCache?.let { cache -> cache.keys.filter { it.key == url }.forEach { cache.remove(it) } }
        // The disk cache is a file, so it is not touched on the main thread.
        thread {
            runCatching { loader.diskCache?.remove(url) }
            handler.post(start)
        }
    }

    private fun showCode() {
        val code = fakeCode(seed)
        runtime.gfx05Image.setImageBitmap(code)
        // Keeps the dots sharp when the small bitmap is scaled up.
        runtime.gfx05Image.drawable.isFilterBitmap = false
        runtime.gfx05Info.text = "Pattern $seed\n${code.width} by ${code.height} pixels, shown at 160 dp"
    }

    /**
     * A bitmap that looks like a QR code: three corner marks and a field of dots picked from
     * [seed]. It encodes nothing. One pixel is one dot; the ImageView scales it up.
     */
    private fun fakeCode(seed: Int): Bitmap {
        val size = CODE_MODULES + CODE_MARGIN * 2
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        bitmap.eraseColor(Color.WHITE)
        fun dot(x: Int, y: Int) = bitmap.setPixel(x + CODE_MARGIN, y + CODE_MARGIN, Color.BLACK)
        val last = CODE_MODULES - 8
        fun inCornerMark(x: Int, y: Int) = (x < 8 && y < 8) || (x >= last && y < 8) || (x < 8 && y >= last)

        val random = Random(seed)
        for (y in 0 until CODE_MODULES) {
            for (x in 0 until CODE_MODULES) {
                if (!inCornerMark(x, y) && random.nextBoolean()) dot(x, y)
            }
        }
        fun cornerMark(left: Int, top: Int) {
            for (dy in 0..6) {
                for (dx in 0..6) {
                    val ring = dx == 0 || dx == 6 || dy == 0 || dy == 6
                    val core = dx in 2..4 && dy in 2..4
                    if (ring || core) dot(left + dx, top + dy)
                }
            }
        }
        cornerMark(0, 0)
        cornerMark(CODE_MODULES - 7, 0)
        cornerMark(0, CODE_MODULES - 7)
        return bitmap
    }

    private companion object {
        const val KEY_SEED = "gfx_05_seed"
        const val LOADING = "loading"
        const val SUCCESS = "success"
        const val ERROR = "error"
        const val CODE_MODULES = 25
        const val CODE_MARGIN = 2
    }
}

/**
 * GFX-06: two icons whose drawing animates between two states. An animated vector plays one
 * way only, so each icon has two: one that draws it and one that takes the drawing back.
 *
 * The check mark is the platform's AnimatedVectorDrawable, the plus AppCompat's
 * AnimatedVectorDrawableCompat.
 */
internal class AnimatedVectors(private val row: ViewsCatGfx06Binding, state: Bundle?) : GraphicsPart {

    private val handler = Handler(Looper.getMainLooper())
    private var checkAtEnd = state?.getBoolean(KEY_CHECK) ?: false
    private var plusAtEnd = state?.getBoolean(KEY_PLUS) ?: false
    private var inFront = false

    private val playBoth = Runnable {
        showCheck(!checkAtEnd, animate = true)
        showPlus(!plusAtEnd, animate = true)
    }

    // While the switch is on, the end of the check mark's animation starts the next round.
    private val whenPlayed = object : Animatable2Compat.AnimationCallback() {
        override fun onAnimationEnd(drawable: Drawable) {
            if (inFront && row.gfx06Loop.isChecked) handler.postDelayed(playBoth, REST_MS)
        }
    }

    init {
        showCheck(checkAtEnd, animate = false)
        showPlus(plusAtEnd, animate = false)
        row.gfx06Check.setOnClickListener { showCheck(!checkAtEnd, animate = true) }
        row.gfx06Plus.setOnClickListener { showPlus(!plusAtEnd, animate = true) }
        row.gfx06Loop.setOnCheckedChangeListener { _, checked ->
            handler.removeCallbacks(playBoth)
            if (checked && inFront) playBoth.run()
        }
    }

    override fun save(state: Bundle) {
        state.putBoolean(KEY_CHECK, checkAtEnd)
        state.putBoolean(KEY_PLUS, plusAtEnd)
    }

    override fun resume() {
        inFront = true
        if (row.gfx06Loop.isChecked) handler.postDelayed(playBoth, REST_MS)
    }

    override fun pause() {
        inFront = false
        handler.removeCallbacks(playBoth)
    }

    override fun destroy() = handler.removeCallbacksAndMessages(null)

    /**
     * The drawable that ends in the wanted state when it is played, or, for a picture that
     * stands still, the one that starts in it.
     */
    private fun pick(atEnd: Boolean, animate: Boolean, forward: Int, backward: Int): Int =
        if (atEnd == animate) forward else backward

    private fun showCheck(atEnd: Boolean, animate: Boolean) {
        checkAtEnd = atEnd
        val drawable = ContextCompat.getDrawable(
            row.root.context,
            pick(atEnd, animate, forward = R.drawable.avd_check, backward = R.drawable.views_cat_gfx_avd_check_back),
        )
        row.gfx06Check.setImageDrawable(drawable)
        row.gfx06CheckLabel.text = if (atEnd) "Check: drawn" else "Check: empty"
        if (animate && drawable is Animatable) {
            AnimatedVectorDrawableCompat.registerAnimationCallback(drawable, whenPlayed)
            drawable.start()
        }
    }

    private fun showPlus(atEnd: Boolean, animate: Boolean) {
        plusAtEnd = atEnd
        val drawable = AnimatedVectorDrawableCompat.create(
            row.root.context,
            pick(atEnd, animate, forward = R.drawable.avd_plus_to_close, backward = R.drawable.views_cat_gfx_avd_close_to_plus),
        )
        row.gfx06Plus.setImageDrawable(drawable)
        row.gfx06Plus.contentDescription = if (atEnd) "Close" else "Add"
        row.gfx06PlusLabel.text = if (atEnd) "Plus: turned to a cross" else "Plus"
        if (animate) drawable?.start()
    }

    private companion object {
        const val KEY_CHECK = "gfx_06_check"
        const val KEY_PLUS = "gfx_06_plus"

        // How long both icons rest in a state before they play the other way.
        const val REST_MS = 700L
    }
}
