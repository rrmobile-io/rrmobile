package io.rrmobile.android.internal.drawing

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.ColorFilter
import android.graphics.drawable.Animatable
import android.graphics.drawable.Drawable
import android.util.Base64
import java.io.ByteArrayOutputStream
import java.util.WeakHashMap

/**
 * Makes the PNG of a small vector drawable that is drawn in one color, such as most icons, so
 * that it is recorded with its pixels (feature spec 005, rules 11 to 20). Main thread only.
 *
 * These are the only pixels the recorder reads. It draws a copy of one vector drawable into a
 * bitmap of its own and reads that bitmap. It never draws a view, the screen or a picture of any
 * other kind, and never changes the app's drawable: the copy gets the drawable's state, level,
 * alpha, layout direction and color filter, and carries its tint, because the tint is part of
 * what a drawable shares with its copies.
 *
 * [limit] is the option `inlineIconSize`, in points. 0 turns this off.
 */
internal class OneColorPictures(
    private val density: Float,
    limit: Int,
    /** The option `maxInlineIconLength`: the longest `data:` URL that is recorded (feature spec 005, rule 5). */
    private val longest: Int,
) {
    private val limit = minOf(limit, LARGEST)

    /** The most pixels the PNG has on a side (rule 14). */
    private val most = minOf(Math.ceil(this.limit * density.toDouble()).toInt(), MOST_PIXELS)

    /**
     * What was made for each drawable: its PNG, or null when it was not one color. Each drawable
     * of the app is drawn once for each look it has (rule 17), and is held weakly.
     */
    private val made = WeakHashMap<Drawable, ArrayList<Made>>()

    /**
     * The PNGs made, by what they show: drawables that show the same, such as one icon in many
     * rows of a list, each a drawable of its own, share one PNG, which is made once.
     */
    private val pngs = HashMap<Int, ArrayList<Png>>()
    private var kept = 0

    /** How many copies of a drawable were drawn, and how many PNGs were made, for the tests. */
    var draws = 0
        private set
    var encodes = 0
        private set

    /** Whether small pictures are recorded with their pixels at all. */
    val on: Boolean get() = limit > 0

    /**
     * Forgets what each drawable showed, so that each is drawn again when it is next read, and,
     * with [made], the PNGs too.
     */
    fun forget(made: Boolean = true) {
        this.made.clear()
        if (!made) return
        pngs.clear()
        kept = 0
    }

    /**
     * The PNG of [drawable] as a `data:` URL, drawn [width] by [height] pixels on the screen.
     * [tint] is the tint the view gives the drawable, where it says: a tint changed through the
     * view makes a new PNG. Null when the drawable is not a vector drawable, is larger than the
     * limit, is not one color, or cannot be drawn.
     */
    fun dataUrl(
        drawable: Drawable,
        width: Float,
        height: Float,
        tint: Any?,
    ): String? {
        if (!on || !isVector(drawable.javaClass) || !OneColor.fits(width, height, limit, density)) return null
        return try {
            val (across, down) = OneColor.size(width, height, most)
            val animated = drawable is Animatable
            val running = animated && (drawable as Animatable).isRunning
            // An animated vector drawable at rest may have run since it was last read, without
            // anything that says so: it is drawn at every reading, and its PNG made only when
            // what it shows has changed. While it runs, it is drawn once (rule 18).
            if (animated && !running) return render(drawable, across, down)
            val look =
                Look(
                    across,
                    down,
                    drawable.state.copyOf(),
                    drawable.level,
                    drawable.alpha,
                    drawable.layoutDirection,
                    drawable.colorFilter,
                    tint,
                    running,
                )
            val list = made.getOrPut(drawable) { ArrayList(2) }
            for (entry in list) if (entry.look == look) return entry.url
            val url = render(drawable, across, down)
            // An icon that keeps changing, such as one whose level moves, keeps a few of its looks.
            if (list.size >= MOST_LOOKS) list.removeAt(0)
            list.add(Made(look, url))
            url
        } catch (_: Throwable) {
            // A picture that cannot be made into a PNG is an empty image (feature spec 005, edge cases).
            null
        }
    }

    /** Draws a copy of [drawable] into a bitmap of the recorder's own and gives its PNG when it is one color. */
    private fun render(
        drawable: Drawable,
        width: Int,
        height: Int,
    ): String? {
        // The app's drawable is never drawn, sized or tinted here (rule 15). Without a copy, nothing is drawn.
        val state = drawable.constantState ?: return null
        val copy = state.newDrawable().mutate()
        // The copy is drawn only when it is a vector drawable too: no code of the app's draws here.
        if (copy === drawable || !isVector(copy.javaClass)) return null
        copy.layoutDirection = drawable.layoutDirection
        copy.state = drawable.state
        copy.level = drawable.level
        copy.alpha = drawable.alpha
        drawable.colorFilter?.let { copy.colorFilter = it }
        copy.setBounds(0, 0, width, height)
        draws++
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        try {
            copy.draw(Canvas(bitmap))
            val pixels = IntArray(width * height)
            bitmap.getPixels(pixels, 0, width, 0, 0, width, height)
            val color = OneColor.of(pixels) ?: return null
            // The PNG holds the one color and the picture's transparency, and nothing else.
            val alphas = OneColor.alphas(pixels)
            val key = (alphas.contentHashCode() * 31 + color) * 31 + width
            val same = pngs[key]
            same?.firstOrNull { it.width == width && it.color == color && it.alphas.contentEquals(alphas) }?.let { return it.url }
            OneColor.paint(pixels, color)
            // Kept as they are: a bitmap that multiplies the transparency in would round the color of its faintest pixels.
            bitmap.isPremultiplied = false
            bitmap.setPixels(pixels, 0, width, 0, 0, width, height)
            val bytes = ByteArrayOutputStream()
            encodes++
            val url =
                if (!bitmap.compress(Bitmap.CompressFormat.PNG, 100, bytes)) {
                    null
                } else {
                    (
                        PREFIX +
                            Base64.encodeToString(bytes.toByteArray(), Base64.NO_WRAP)
                    ).takeIf { it.length <= longest }
                }
            // A longer one is left out (rule 14). What is kept is bounded: past that, it starts again.
            if (kept + alphas.size > MOST_KEPT) {
                pngs.clear()
                kept = 0
            }
            kept += alphas.size
            (same ?: ArrayList<Png>(1).also { pngs[key] = it }).add(Png(width, color, alphas, url))
            return url
        } finally {
            bitmap.recycle()
        }
    }

    /** A PNG that was made, with what it shows: its width, its one color and the transparency of each pixel. */
    private class Png(
        val width: Int,
        val color: Int,
        val alphas: ByteArray,
        val url: String?,
    )

    /** What decides how a drawable looks, beside the picture it shares with its copies. */
    private class Look(
        val width: Int,
        val height: Int,
        val state: IntArray,
        val level: Int,
        val alpha: Int,
        val direction: Int,
        val filter: ColorFilter?,
        val tint: Any?,
        /** An animated vector drawable that runs is drawn once, not on every frame (rule 18). */
        val running: Boolean,
    ) {
        override fun equals(other: Any?): Boolean =
            other is Look && width == other.width && height == other.height &&
                level == other.level && alpha == other.alpha && direction == other.direction && running == other.running &&
                filter === other.filter && tint == other.tint && state.contentEquals(other.state)

        override fun hashCode(): Int = (width * 31 + height) * 31 + state.contentHashCode()
    }

    private class Made(
        val look: Look,
        val url: String?,
    )

    companion object {
        /** The largest `inlineIconSize` that is used, in points. */
        const val LARGEST = 1024

        /** The most pixels a side of the bitmap has, whatever the limit, so that drawing one stays cheap. */
        const val MOST_PIXELS = 1024

        const val PREFIX = "data:image/png;base64,"

        private const val MOST_LOOKS = 8

        /** How many bytes of transparency the PNGs that were made may keep, about 50 icons of 36 dp. */
        private const val MOST_KEPT = 512 * 1024

        /**
         * The vector drawables, by class name (rule 11): AndroidX's come with the app. Every other
         * picture, a bitmap above all, is never drawn, and so is a class that extends one of
         * these: its drawing code is the app's, and could draw anything.
         */
        private val VECTORS =
            setOf(
                "android.graphics.drawable.VectorDrawable",
                "android.graphics.drawable.AnimatedVectorDrawable",
                "androidx.vectordrawable.graphics.drawable.VectorDrawableCompat",
                "androidx.vectordrawable.graphics.drawable.AnimatedVectorDrawableCompat",
            )

        /** True for a drawable of one of the vector drawable classes itself. */
        fun isVector(type: Class<*>): Boolean = type.name in VECTORS
    }
}

/**
 * The rules about pixels that need no Android: whether a picture is small enough, how large its
 * PNG is, and whether it is drawn in one color (feature spec 005, rules 11, 13 and 14).
 */
internal object OneColor {
    /**
     * How far apart two colors may be, per channel, after each is multiplied by the pixel's
     * transparency, and still count as one: the rounding of a pixel kept with its transparency
     * already multiplied in, as Android keeps it.
     */
    private const val ROUNDING = 2

    /**
     * Whether a picture drawn [width] by [height] pixels is no larger than [limit] points on
     * either side. A pixel more is allowed for the rounding of the view's bounds to whole pixels.
     */
    fun fits(
        width: Float,
        height: Float,
        limit: Int,
        density: Float,
    ): Boolean {
        if (limit <= 0 || width <= 0f || height <= 0f) return false
        val most = limit * density + 1f
        return width <= most && height <= most
    }

    /** The PNG's size for a picture drawn [width] by [height] pixels: as drawn, scaled down to [most] pixels on its longer side, never up. */
    fun size(
        width: Float,
        height: Float,
        most: Int,
    ): Pair<Int, Int> {
        val scale = minOf(1f, most / maxOf(width, height))
        return Pair(maxOf(1, Math.round(width * scale)).coerceAtMost(most), maxOf(1, Math.round(height * scale)).coerceAtMost(most))
    }

    /**
     * The one color of [pixels], colors with their transparency not multiplied in (as
     * `Bitmap.getPixels` gives them), as an opaque color. Every pixel that is not fully
     * transparent must have it, whatever its transparency. Null when there are several, or none.
     */
    fun of(pixels: IntArray): Int? {
        var most = 0
        var color = 0
        for (pixel in pixels) {
            val alpha = pixel ushr 24
            if (alpha > most) {
                most = alpha
                color = pixel
                if (alpha == 255) break
            }
        }
        if (most == 0) return null
        val red = (color shr 16) and 0xFF
        val green = (color shr 8) and 0xFF
        val blue = color and 0xFF
        val allowed = ROUNDING * 255
        for (pixel in pixels) {
            val alpha = pixel ushr 24
            if (alpha == 0) continue
            if (Math.abs(((pixel shr 16) and 0xFF) - red) * alpha > allowed) return null
            if (Math.abs(((pixel shr 8) and 0xFF) - green) * alpha > allowed) return null
            if (Math.abs((pixel and 0xFF) - blue) * alpha > allowed) return null
        }
        return color or (0xFF shl 24)
    }

    /** The transparency of each pixel. */
    fun alphas(pixels: IntArray): ByteArray = ByteArray(pixels.size) { (pixels[it] ushr 24).toByte() }

    /** Gives every pixel that is not fully transparent [color], keeping its transparency. */
    fun paint(
        pixels: IntArray,
        color: Int,
    ) {
        val rgb = color and 0xFFFFFF
        for (index in pixels.indices) {
            val alpha = pixels[index] ushr 24
            pixels[index] = if (alpha == 0) 0 else (alpha shl 24) or rgb
        }
    }
}
