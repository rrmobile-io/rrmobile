package com.horcrux.svg

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
import android.view.View
import android.widget.FrameLayout

/**
 * A stand-in for the view of an `<Svg>` of react-native-svg, which draws its shapes into a bitmap
 * of its own, keeps it until something changes, and gives Android that (feature spec 010, rule 29).
 */
class SvgView(
    context: Context,
    private val shapes: (Canvas) -> Unit,
) : FrameLayout(context) {
    private var mBitmap: Bitmap? = null
    private var mCanvas: Canvas? = null

    /** How often the shapes were drawn, by the view itself or by the recorder. */
    var runs = 0

    val canvas: Canvas? get() = mCanvas

    init {
        setWillNotDraw(false)
    }

    /** Something changed: the library throws its bitmap away. */
    fun change() {
        mBitmap = null
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val bitmap =
            mBitmap ?: Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).also {
                mBitmap = it
                drawChildren(Canvas(it))
            }
        canvas.drawBitmap(bitmap, 0f, 0f, null)
    }

    @Suppress("unused")
    fun getDefinedBrush(name: String): Brush? = if (name == "sunset") Brush(Numbers(0, 0xFFFF6600.toInt(), 1, 0xFF3366CC.toInt())) else null

    @Synchronized
    fun drawChildren(canvas: Canvas) {
        runs++
        mCanvas = canvas
        shapes(canvas)
        for (index in 0 until childCount) {
            (getChildAt(index) as? TSpanView)?.drawLetters(canvas)
            (getChildAt(index) as? PathView)?.drawShape(canvas)
        }
    }
}

/** The library's gradient, which an `<Svg>` keeps by its name: the place and the color of each stop. */
class Brush(
    @Suppress("unused") private val mColors: Numbers,
)

/** What the library's props are, React Native's `ReadableArray`, with the two getters that are read. */
class Numbers(
    private vararg val items: Any,
) {
    fun getInt(index: Int): Int = items[index] as Int

    fun getString(index: Int): String = items[index] as String
}

/** A stand-in for a `<Path>` filled with the gradient `sunset`. */
class PathView(
    context: Context,
) : View(context) {
    private val mPath = Path().also { it.addRect(0f, 0f, 20f, 20f, Path.Direction.CW) }

    @Suppress("unused")
    val fill = Numbers(1, "sunset")

    @Suppress("unused")
    val fillOpacity = 0.5f

    fun drawShape(canvas: Canvas) {
        val shader = LinearGradient(0f, 0f, 20f, 20f, 0xFFFF6600.toInt(), 0xFF3366CC.toInt(), Shader.TileMode.CLAMP)
        canvas.drawPath(mPath, Paint().also { it.shader = shader })
    }
}

/** A stand-in for the letters of an SVG's text, which the library draws as a path it keeps. */
class TSpanView(
    context: Context,
) : View(context) {
    private var mPath: Path? = null

    fun drawLetters(canvas: Canvas) {
        val path =
            mPath ?: Path().also {
                it.addRect(1f, 1f, 9f, 9f, Path.Direction.CW)
                mPath = it
            }
        canvas.drawPath(path, Paint().apply { color = 0xFFCC0000.toInt() })
    }

    /** As the library does for a text that is used again in another place. */
    fun forget() {
        mPath = null
    }
}

/** A stand-in for a `<ClipPath>`. */
class ClipPathView(
    context: Context,
) : FrameLayout(context)

/** A stand-in for a `<Use>`. */
class UseView(
    context: Context,
) : View(context)
