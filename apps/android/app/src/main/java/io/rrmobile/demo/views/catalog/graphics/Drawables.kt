package io.rrmobile.demo.views.catalog.graphics

import android.content.res.Resources
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.ImageDecoder
import android.graphics.Outline
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.drawable.AnimatedImageDrawable
import android.graphics.drawable.AnimationDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.PaintDrawable
import android.graphics.drawable.TransitionDrawable
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.ViewOutlineProvider
import android.widget.TextView
import androidx.annotation.RequiresApi
import androidx.appcompat.graphics.drawable.AnimatedStateListDrawableCompat
import androidx.core.content.ContextCompat
import androidx.core.graphics.withClip
import androidx.core.view.isVisible
import com.google.android.material.slider.Slider
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatGfxBinding
import io.rrmobile.demo.views.ui.dp
import java.util.Locale

/**
 * GFX-V01 to GFX-V07 and GFX-V09: the rows about drawables. The drawables themselves are XML
 * files in res/drawable, set in the layouts. This sets what only code can: levels, states,
 * drawables that are classes of the app, outlines, and what the controls do.
 */
internal class DrawableRows(binding: ViewsCatGfxBinding, state: Bundle?) : GraphicsPart {

    private val context = binding.root.context
    private val levels = binding.gfxV01
    private val states = binding.gfxV02
    private val pixels = binding.gfxV03
    private val frames = binding.gfxV04
    private val filters = binding.gfxV09

    private var presses = state?.getInt(KEY_PRESSES) ?: 0
    private var rippleTaps = state?.getInt(KEY_RIPPLE_TAPS) ?: 0
    private var secondLayer = state?.getBoolean(KEY_SECOND_LAYER) ?: false
    private var plays = state?.getInt(KEY_PLAYS) ?: 0
    private var filterTaps = state?.getInt(KEY_FILTER_TAPS) ?: 0
    private var inFront = false

    // The animated WebP as a drawable that can play. Null before Android 9.
    private var animatedPicture: Drawable? = null
    private val frameAnimation = frames.gfxV04Image.drawable as AnimationDrawable

    init {
        setUpLevels()
        setUpStates()
        setUpPixels()
        setUpFrames()
        setUpOwnDrawables(binding)
        setUpOutlines(binding)
        setUpFilters()
    }

    override fun save(state: Bundle) {
        state.putInt(KEY_PRESSES, presses)
        state.putInt(KEY_RIPPLE_TAPS, rippleTaps)
        state.putBoolean(KEY_SECOND_LAYER, secondLayer)
        state.putInt(KEY_PLAYS, plays)
        state.putInt(KEY_FILTER_TAPS, filterTaps)
    }

    override fun resume() {
        inFront = true
        playAnimatedPicture()
        if (frames.gfxV04Loop.isChecked) loopFrames()
    }

    override fun pause() {
        inFront = false
        playAnimatedPicture()
        frameAnimation.stop()
    }

    // GFX-V01: one slider sets the level of the three drawables that draw by it.
    private fun setUpLevels() {
        fun show(level: Int) {
            levels.gfxV01Clip.background.level = level
            levels.gfxV01Scale.background.level = level
            levels.gfxV01Rotate.setImageLevel(level)
            levels.gfxV01LevelCaption.text = "Level: $level of 10000"
        }
        levels.gfxV01Level.keepFromBackGesture()
        levels.gfxV01Level.addOnChangeListener { _, value, _ -> show(value.toInt()) }
        show(levels.gfxV01Level.value.toInt())
    }

    // GFX-V02.
    private fun setUpStates() {
        states.gfxV02StateSelected.isSelected = true
        states.gfxV02StateActivated.isActivated = true
        states.gfxV02StatePress.setOnClickListener {
            presses++
            states.gfxV02Presses.text = "Presses: $presses"
        }
        states.gfxV02Presses.text = "Presses: $presses"

        listOf(states.gfxV02Signal0, states.gfxV02Signal1, states.gfxV02Signal2, states.gfxV02Signal3, states.gfxV02Signal4)
            .forEachIndexed { level, image -> image.setImageLevel(level) }

        val transition = states.gfxV02Transition.background as TransitionDrawable
        transition.isCrossFadeEnabled = true
        if (secondLayer) transition.startTransition(0)
        fun showLayer() {
            states.gfxV02TransitionState.text = if (secondLayer) "Showing layer 2" else "Showing layer 1"
        }
        states.gfxV02Transition.setOnClickListener {
            secondLayer = !secondLayer
            if (secondLayer) transition.startTransition(FADE_MS) else transition.reverseTransition(FADE_MS)
            showLayer()
        }
        showLayer()

        // The first check box gets the platform's drawable from its layout. This one gets
        // AppCompat's, which reads the same file.
        states.gfxV02AslCompat.buttonDrawable =
            AnimatedStateListDrawableCompat.create(context, R.drawable.views_cat_gfx_asl_check, context.theme)

        states.gfxV02Ripple.setOnClickListener {
            rippleTaps++
            states.gfxV02RippleTaps.text = "Taps: $rippleTaps"
        }
        states.gfxV02RippleTaps.text = "Taps: $rippleTaps"
    }

    // GFX-V03.
    private fun setUpPixels() {
        val icon = pixels.gfxV03Adaptive.drawable
        pixels.gfxV03AdaptiveClass.text = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            "Drawn by ${icon.javaClass.simpleName}"
        } else {
            "Android ${Build.VERSION.RELEASE} has no adaptive icons: the two layers, uncut"
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            animatedPicture = decodeAnimated(context.resources)?.also(pixels.gfxV03Animated::setImageDrawable)
        }
        if (animatedPicture == null) {
            pixels.gfxV03AnimatedNote.isVisible = true
            pixels.gfxV03AnimatedNote.text = "Android ${Build.VERSION.RELEASE} shows the first frame only. " +
                "AnimatedImageDrawable needs Android 9 or later."
            pixels.gfxV03Animate.isEnabled = false
        }
        pixels.gfxV03Animate.setOnCheckedChangeListener { _, _ -> playAnimatedPicture() }
    }

    /** The animated WebP as an AnimatedImageDrawable that repeats without end, or null if it cannot be read. */
    @RequiresApi(Build.VERSION_CODES.P)
    private fun decodeAnimated(resources: Resources): Drawable? {
        val source = ImageDecoder.createSource(resources, R.drawable.views_cat_gfx_orbit)
        val drawable = runCatching { ImageDecoder.decodeDrawable(source) }.getOrNull() as? AnimatedImageDrawable
        drawable?.repeatCount = AnimatedImageDrawable.REPEAT_INFINITE
        return drawable
    }

    /** Plays the animated picture while its switch is on and the section is in front. */
    private fun playAnimatedPicture() {
        val picture = animatedPicture
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P || picture !is AnimatedImageDrawable) return
        if (inFront && pixels.gfxV03Animate.isChecked) picture.start() else picture.stop()
    }

    // GFX-V04.
    private fun setUpFrames() {
        frames.gfxV04PlayOnce.setOnClickListener {
            // Turning the loop off stops the animation, so it can start again from its first frame.
            frames.gfxV04Loop.isChecked = false
            plays++
            frameAnimation.stop()
            frameAnimation.isOneShot = true
            frameAnimation.start()
            frames.gfxV04State.text = "Played once: $plays"
        }
        frames.gfxV04Loop.setOnCheckedChangeListener { _, checked ->
            if (checked) {
                if (inFront) loopFrames()
            } else {
                frameAnimation.stop()
                frames.gfxV04State.text = "Stopped"
            }
        }
        if (plays > 0) frames.gfxV04State.text = "Played once: $plays"
    }

    private fun loopFrames() {
        frameAnimation.stop()
        frameAnimation.isOneShot = false
        frameAnimation.start()
        frames.gfxV04State.text = "Looping"
    }

    // GFX-V06: one drawable class of the app in three places, and a PaintDrawable.
    private fun setUpOwnDrawables(binding: ViewsCatGfxBinding) {
        val row = binding.gfxV06
        val orange = ContextCompat.getColor(context, R.color.views_cat_gfx_orange)
        val navy = ContextCompat.getColor(context, R.color.views_cat_gfx_navy)
        val cream = ContextCompat.getColor(context, R.color.views_cat_gfx_cream)
        fun stripes(size: Int) = StripesDrawable(first = navy, second = cream, stripe = context.dp(5f), size = size)
        row.gfxV06Background.background = stripes(size = -1)
        row.gfxV06Image.setImageDrawable(stripes(size = context.dp(48)))
        row.gfxV06Compound.setCompoundDrawablesRelativeWithIntrinsicBounds(stripes(size = context.dp(32)), null, null, null)
        row.gfxV06Paint.background = PaintDrawable(orange).apply { setCornerRadius(context.dp(16f)) }
    }

    // GFX-V07.
    private fun setUpOutlines(binding: ViewsCatGfxBinding) {
        val row = binding.gfxV07
        // The outline of each frame is the shape of its background. The frame cuts its children to it.
        row.gfxV07Rounded.clipToOutline = true
        row.gfxV07Circle.clipToOutline = true

        row.gfxV07Background.outlineProvider = ViewOutlineProvider.BACKGROUND
        row.gfxV07Bounds.outlineProvider = ViewOutlineProvider.BOUNDS
        row.gfxV07PaddedBounds.outlineProvider = ViewOutlineProvider.PADDED_BOUNDS
        // A provider of the app: an oval that is lower than the view. The view is cut to it too.
        val inset = context.dp(10)
        row.gfxV07Custom.outlineProvider = object : ViewOutlineProvider() {
            override fun getOutline(view: View, outline: Outline) {
                outline.setOval(0, inset, view.width, view.height - inset)
            }
        }
        row.gfxV07Custom.clipToOutline = true
    }

    // GFX-V09: every slider sets its property on the view and on the button.
    private fun setUpFilters() {
        fun bind(slider: Slider, caption: TextView, name: String, digits: Int, set: (Float) -> Unit) {
            fun show(value: Float) {
                set(value)
                caption.text = String.format(Locale.US, "%s = %.${digits}f", name, value)
            }
            slider.keepFromBackGesture()
            slider.addOnChangeListener { _, value, _ -> show(value) }
            show(slider.value)
        }
        val view = filters.gfxV09View
        val button = filters.gfxV09Button
        bind(filters.gfxV09Saturation, filters.gfxV09SaturationCaption, "saturation", 1) {
            view.saturation = it
            button.saturation = it
        }
        bind(filters.gfxV09Contrast, filters.gfxV09ContrastCaption, "contrast", 1) {
            view.contrast = it
            button.contrast = it
        }
        bind(filters.gfxV09Warmth, filters.gfxV09WarmthCaption, "warmth", 1) {
            view.warmth = it
            button.warmth = it
        }
        bind(filters.gfxV09Crossfade, filters.gfxV09CrossfadeCaption, "crossfade", 2) {
            view.crossfade = it
            button.crossfade = it
        }
        bind(filters.gfxV09Roundpercent, filters.gfxV09RoundpercentCaption, "roundPercent", 2) {
            view.roundPercent = it
            button.roundPercent = it
        }
        button.setOnClickListener {
            filterTaps++
            filters.gfxV09Taps.text = "Taps on the button: $filterTaps"
        }
        filters.gfxV09Taps.text = "Taps on the button: $filterTaps"
    }

    private companion object {
        const val KEY_PRESSES = "gfx_v02_presses"
        const val KEY_RIPPLE_TAPS = "gfx_v02_ripple_taps"
        const val KEY_SECOND_LAYER = "gfx_v02_second_layer"
        const val KEY_PLAYS = "gfx_v04_plays"
        const val KEY_FILTER_TAPS = "gfx_v09_taps"
        const val FADE_MS = 400
    }
}

/**
 * GFX-V06: a drawable that is a class of the app. It draws diagonal stripes in two colors with
 * its own code, and no file in res/drawable describes it.
 *
 * @param stripe the width of one stripe, in pixels
 * @param size the width and height the drawable asks for, in pixels, or -1 for none: a
 *   background fills its view, a compound drawable needs a size of its own
 */
internal class StripesDrawable(
    private val first: Int,
    second: Int,
    private val stripe: Float,
    private val size: Int,
) : Drawable() {

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = second
        strokeWidth = stripe
    }

    override fun draw(canvas: Canvas) {
        val area = bounds
        canvas.withClip(area) {
            drawColor(first)
            // Lines that rise to the right, one stripe wide and one stripe apart.
            val step = stripe * 2 * SQRT_2
            val height = area.height().toFloat()
            var x = area.left - height
            while (x < area.right) {
                drawLine(x, area.bottom.toFloat(), x + height, area.top.toFloat(), paint)
                x += step
            }
        }
    }

    override fun getIntrinsicWidth(): Int = size

    override fun getIntrinsicHeight(): Int = size

    override fun setAlpha(alpha: Int) {
        paint.alpha = alpha
        invalidateSelf()
    }

    override fun setColorFilter(colorFilter: ColorFilter?) {
        paint.colorFilter = colorFilter
        invalidateSelf()
    }

    @Deprecated("Deprecated in Java", ReplaceWith("PixelFormat.TRANSLUCENT", "android.graphics.PixelFormat"))
    override fun getOpacity(): Int = PixelFormat.TRANSLUCENT

    private companion object {
        const val SQRT_2 = 1.4142135f
    }
}
