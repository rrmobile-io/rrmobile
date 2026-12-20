package io.rrmobile.demo.views.catalog.graphics

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import android.graphics.DashPathEffect
import android.graphics.LinearGradient
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.SweepGradient
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.util.AttributeSet
import android.util.TypedValue
import android.view.View
import androidx.core.content.ContextCompat
import androidx.core.graphics.withSave
import androidx.core.graphics.withTranslation
import io.rrmobile.demo.R
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin
import com.google.android.material.R as MaterialR

private fun Context.sp(value: Float): Float =
    TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, value, resources.displayMetrics)

/**
 * GFX-07: lines, arcs and a path, drawn in onDraw. It draws what the first frame of the Canvas
 * row in the Compose catalog draws, with the same calls.
 */
class ShapesDrawingView @JvmOverloads constructor(context: Context, attrs: AttributeSet? = null) : View(context, attrs) {

    private val line = context.themeColor(MaterialR.attr.colorOnSurface)
    private val accent = context.themeColor(MaterialR.attr.colorTertiary)
    private val soft = context.themeColor(MaterialR.attr.colorPrimaryContainer)

    private val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE }
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
    private val dashes = DashPathEffect(floatArrayOf(context.dp(10f), context.dp(6f)), 0f)
    private val wave = Path()
    private val filled = Path()
    private val box = RectF()

    override fun onDraw(canvas: Canvas) {
        val pad = context.dp(16f)
        val third = (width - pad * 2) / 3f

        // Lines: thin, thick with round ends, dashed.
        val lineEnd = pad + third - pad
        stroke.pathEffect = null
        stroke.color = line
        stroke.strokeWidth = context.dp(1f)
        stroke.strokeCap = Paint.Cap.BUTT
        canvas.drawLine(pad, pad * 1.5f, lineEnd, pad * 1.5f, stroke)
        stroke.color = accent
        stroke.strokeWidth = context.dp(8f)
        stroke.strokeCap = Paint.Cap.ROUND
        canvas.drawLine(pad, pad * 3.5f, lineEnd, pad * 3.5f, stroke)
        stroke.color = line
        stroke.strokeWidth = context.dp(3f)
        stroke.strokeCap = Paint.Cap.BUTT
        stroke.pathEffect = dashes
        canvas.drawLine(pad, pad * 5.5f, lineEnd, height - pad, stroke)
        stroke.pathEffect = null

        // Arcs: an open stroke and a filled wedge.
        val arcSide = min(third - pad, height - pad * 2)
        val arcLeft = pad + third
        stroke.strokeWidth = context.dp(6f)
        stroke.strokeCap = Paint.Cap.ROUND
        box.set(arcLeft, pad, arcLeft + arcSide, pad + arcSide)
        canvas.drawArc(box, 135f, 270f, false, stroke)
        fill.color = accent
        box.inset(arcSide * 0.2f, arcSide * 0.2f)
        canvas.drawArc(box, -90f, 120f, true, fill)

        // A path: a wave made of two curves, filled down to the bottom and outlined on top.
        val left = pad + third * 2
        val right = width - pad
        val middle = height / 2f
        val quarter = (right - left) / 4f
        wave.rewind()
        wave.moveTo(left, middle)
        wave.cubicTo(left + quarter, pad, left + quarter, pad, left + quarter * 2, middle)
        wave.cubicTo(left + quarter * 3, height - pad, left + quarter * 3, height - pad, right, middle)
        filled.rewind()
        filled.addPath(wave)
        filled.lineTo(right, height - pad)
        filled.lineTo(left, height - pad)
        filled.close()
        fill.color = soft
        canvas.drawPath(filled, fill)
        stroke.strokeWidth = context.dp(3f)
        canvas.drawPath(wave, stroke)
    }
}

/**
 * GFX-07: text drawn in onDraw. A title and a price tag with drawText, and a sentence that a
 * StaticLayout breaks into lines. The text is on screen, but there is no TextView.
 */
class TextDrawingView @JvmOverloads constructor(context: Context, attrs: AttributeSet? = null) : View(context, attrs) {

    private val pad = context.dp(16f)
    private val gap = context.dp(8f)
    private val tagPad = context.dp(8f)

    private val title = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(MaterialR.attr.colorOnSurface)
        textSize = context.sp(20f)
        typeface = Typeface.DEFAULT_BOLD
    }
    private val body = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(MaterialR.attr.colorOnSurfaceVariant)
        textSize = context.sp(12f)
    }
    private val price = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(MaterialR.attr.colorOnTertiary)
        textSize = context.sp(14f)
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
    }
    private val tag = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = context.themeColor(MaterialR.attr.colorTertiary) }
    private val tagBox = RectF()
    private var sentence: StaticLayout? = null

    private fun Paint.lineHeight(): Float = fontMetrics.descent - fontMetrics.ascent

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val width = getDefaultSize(suggestedMinimumWidth, widthMeasureSpec)
        val textWidth = (width - pad * 2).toInt().coerceAtLeast(1)
        val layout = StaticLayout.Builder.obtain(SENTENCE, 0, SENTENCE.length, body, textWidth)
            .setAlignment(Layout.Alignment.ALIGN_NORMAL)
            .build()
        sentence = layout
        val wanted = pad + title.lineHeight() + gap + layout.height + gap + price.lineHeight() + tagPad + pad
        setMeasuredDimension(width, resolveSize(wanted.toInt(), heightMeasureSpec))
    }

    override fun onDraw(canvas: Canvas) {
        canvas.drawText(TITLE, pad, pad - title.fontMetrics.ascent, title)

        val top = pad + title.lineHeight() + gap
        val layout = sentence ?: return
        canvas.withTranslation(pad, top) { layout.draw(this) }

        val tagTop = top + layout.height + gap
        val tagHeight = price.lineHeight() + tagPad
        tagBox.set(pad, tagTop, pad + price.measureText(PRICE) + tagPad * 2, tagTop + tagHeight)
        canvas.drawRoundRect(tagBox, context.dp(6f), context.dp(6f), tag)
        canvas.drawText(PRICE, pad + tagPad, tagTop + tagPad / 2 - price.fontMetrics.ascent, price)
    }

    private companion object {
        const val TITLE = "Drawn on a canvas"
        const val SENTENCE = "A StaticLayout breaks this sentence into lines that fit the width of the view, " +
            "the way a TextView does for its own text."
        const val PRICE = "\$49.00"
    }
}

/** GFX-07: a small bar chart, drawn in onDraw: orders on each day of one week. */
class ChartDrawingView @JvmOverloads constructor(context: Context, attrs: AttributeSet? = null) : View(context, attrs) {

    private val orders = listOf(12, 24, 9, 22, 27, 31, 13)
    private val days = listOf("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")

    private val line = context.themeColor(MaterialR.attr.colorOnSurface)
    private val accent = context.themeColor(MaterialR.attr.colorTertiary)

    private val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = context.dp(1f)
    }
    private val bar = Paint(Paint.ANTI_ALIAS_FLAG)
    private val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(MaterialR.attr.colorOnSurfaceVariant)
        textSize = context.sp(11f)
        textAlign = Paint.Align.CENTER
    }
    private val dashes = DashPathEffect(floatArrayOf(context.dp(6f), context.dp(4f)), 0f)
    private val box = RectF()

    override fun onDraw(canvas: Canvas) {
        val pad = context.dp(16f)
        val labelHeight = context.dp(20f)
        val chartBottom = height - pad - labelHeight
        val chartHeight = chartBottom - pad * 2
        val slot = (width - pad * 2) / orders.size
        val barWidth = slot * 0.55f
        val highest = orders.max()
        val average = orders.average().toFloat()

        // The axis and the dashed line of the average.
        stroke.pathEffect = null
        stroke.color = line
        canvas.drawLine(pad, chartBottom, width - pad, chartBottom, stroke)
        val averageY = chartBottom - chartHeight * (average / highest)
        stroke.pathEffect = dashes
        stroke.color = accent
        canvas.drawLine(pad, averageY, width - pad, averageY, stroke)

        orders.forEachIndexed { index, count ->
            val barHeight = chartHeight * (count.toFloat() / highest)
            val left = pad + slot * index + (slot - barWidth) / 2
            bar.color = if (count == highest) accent else line
            box.set(left, chartBottom - barHeight, left + barWidth, chartBottom)
            canvas.drawRoundRect(box, context.dp(3f), context.dp(3f), bar)
            val middle = left + barWidth / 2
            canvas.drawText(count.toString(), middle, chartBottom - barHeight - context.dp(2f) - label.fontMetrics.descent, label)
            canvas.drawText(days[index], middle, chartBottom + context.dp(4f) - label.fontMetrics.ascent, label)
        }
    }
}

/**
 * GFX-08: a rounded block with a shadow on the inside of its edge. Views have no inner shadow,
 * so the view draws one: a wide, blurred line just outside the block, moved a little and cut
 * to the block's shape.
 */
class InnerShadowView @JvmOverloads constructor(context: Context, attrs: AttributeSet? = null) : View(context, attrs) {

    private val radius = context.dp(12f)
    private val spread = context.dp(8f)
    private val offset = context.dp(3f)

    private val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = context.themeColor(MaterialR.attr.colorPrimaryContainer) }
    private val shadow = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = spread * 2
        color = context.themeColor(MaterialR.attr.colorOnSurface)
        alpha = 153
        maskFilter = BlurMaskFilter(spread, BlurMaskFilter.Blur.NORMAL)
    }
    private val shape = Path()
    private val box = RectF()

    init {
        // Before Android 9 a blurred line needs software drawing.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) setLayerType(LAYER_TYPE_SOFTWARE, null)
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        box.set(0f, 0f, w.toFloat(), h.toFloat())
        shape.rewind()
        shape.addRoundRect(box, radius, radius, Path.Direction.CW)
    }

    override fun onDraw(canvas: Canvas) {
        canvas.drawPath(shape, fill)
        canvas.withSave {
            clipPath(shape)
            translate(offset, offset)
            box.set(-spread, -spread, width + spread, height + spread)
            drawRoundRect(box, radius + spread, radius + spread, shadow)
        }
    }
}

/**
 * GFX-V08: one feature of Canvas or Paint, drawn in a square. `app:gfxFeature` picks the
 * feature, so the row has one view for each. The colors are fixed, as they are for the
 * gradients of the section.
 */
class CanvasFeatureView @JvmOverloads constructor(context: Context, attrs: AttributeSet? = null) : View(context, attrs) {

    private val feature: Int

    private val orange = ContextCompat.getColor(context, R.color.views_cat_gfx_orange)
    private val navy = ContextCompat.getColor(context, R.color.views_cat_gfx_navy)
    private val cream = ContextCompat.getColor(context, R.color.views_cat_gfx_cream)
    private val blue = ContextCompat.getColor(context, R.color.views_cat_gfx_blue)
    private val ink = context.themeColor(MaterialR.attr.colorOnSurface)

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val layerPaint = Paint()
    private val path = Path()
    private val box = RectF()
    private val matrix = Matrix()
    private var tile: Bitmap? = null
    private var pattern: Bitmap? = null

    init {
        val values = context.obtainStyledAttributes(attrs, R.styleable.GfxCanvasFeatureView)
        feature = values.getInt(R.styleable.GfxCanvasFeatureView_gfxFeature, LINEAR_GRADIENT)
        values.recycle()
        if (feature == BITMAP_SHADER) tile = BitmapFactory.decodeResource(resources, R.drawable.views_cat_gfx_tile)
        if (feature == BITMAP_MATRIX) pattern = BitmapFactory.decodeResource(resources, R.drawable.catalog_pattern)
        // Before Android 9 a blur and a shadow under a shape need software drawing.
        val soft = feature == BLUR_MASK_FILTER || feature == SHADOW_LAYER
        if (soft && Build.VERSION.SDK_INT < Build.VERSION_CODES.P) setLayerType(LAYER_TYPE_SOFTWARE, null)
    }

    /** Sets up what depends on the size: shaders and paths are made once, not on every draw. */
    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        val width = w.toFloat()
        val height = h.toFloat()
        val middleX = width / 2
        val middleY = height / 2
        val pad = context.dp(8f)
        paint.reset()
        paint.isAntiAlias = true
        path.rewind()
        when (feature) {
            LINEAR_GRADIENT -> paint.shader = LinearGradient(0f, 0f, width, height, orange, navy, Shader.TileMode.CLAMP)
            RADIAL_GRADIENT -> paint.shader = RadialGradient(
                middleX, middleY, middleX - pad, intArrayOf(cream, orange, navy), null, Shader.TileMode.CLAMP,
            )
            SWEEP_GRADIENT -> paint.shader = SweepGradient(middleX, middleY, intArrayOf(orange, cream, blue, navy, orange), null)
            BITMAP_SHADER -> tile?.let { paint.shader = BitmapShader(it, Shader.TileMode.REPEAT, Shader.TileMode.MIRROR) }
            CLIP_PATH -> star(middleX, middleY, middleX - pad)
            TEXT_ON_PATH -> {
                box.set(pad * 2, pad * 2.5f, width - pad * 2, height + middleY)
                path.addArc(box, 180f, 180f)
                paint.color = ink
                paint.textSize = context.sp(12f)
                paint.textAlign = Paint.Align.CENTER
            }
            DASH_PATH_EFFECT -> {
                path.moveTo(pad, middleY)
                path.cubicTo(width * 0.3f, pad, width * 0.3f, pad, middleX, middleY)
                path.cubicTo(width * 0.7f, height - pad, width * 0.7f, height - pad, width - pad, middleY)
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = context.dp(3f)
                paint.strokeCap = Paint.Cap.ROUND
                paint.pathEffect = DashPathEffect(floatArrayOf(context.dp(8f), context.dp(6f)), 0f)
            }
            BLUR_MASK_FILTER -> {
                paint.color = orange
                paint.maskFilter = BlurMaskFilter(context.dp(8f), BlurMaskFilter.Blur.NORMAL)
            }
            SHADOW_LAYER -> {
                paint.color = cream
                paint.setShadowLayer(context.dp(6f), context.dp(3f), context.dp(4f), navy)
            }
        }
    }

    /** A five-pointed star around ([x], [y]). */
    private fun star(x: Float, y: Float, radius: Float) {
        for (point in 0 until 10) {
            val reach = if (point % 2 == 0) radius else radius * 0.45f
            val angle = Math.toRadians(-90.0 + point * 36.0)
            val px = x + reach * cos(angle).toFloat()
            val py = y + reach * sin(angle).toFloat()
            if (point == 0) path.moveTo(px, py) else path.lineTo(px, py)
        }
        path.close()
    }

    override fun onDraw(canvas: Canvas) {
        val width = width.toFloat()
        val height = height.toFloat()
        val middleX = width / 2
        val middleY = height / 2
        val pad = context.dp(8f)
        val corner = context.dp(16f)
        box.set(pad, pad, width - pad, height - pad)
        when (feature) {
            LINEAR_GRADIENT -> canvas.drawRoundRect(box, corner, corner, paint)
            RADIAL_GRADIENT, SWEEP_GRADIENT -> canvas.drawCircle(middleX, middleY, middleX - pad, paint)
            BITMAP_SHADER -> canvas.drawOval(box, paint)
            CLIP_PATH -> canvas.withSave {
                // Everything drawn after the clip shows only inside the star.
                clipPath(path)
                drawColor(navy)
                paint.color = cream
                paint.strokeWidth = context.dp(6f)
                var x = -height
                while (x < width) {
                    drawLine(x, height, x + height, 0f, paint)
                    x += context.dp(14f)
                }
            }
            SAVE_LAYER_ALPHA -> {
                // The two discs are drawn into a layer, and the layer is drawn half clear: the
                // place where they overlap is no darker than the rest.
                canvas.saveLayerAlpha(0f, 0f, width, height, 128)
                paint.color = orange
                canvas.drawCircle(width * 0.38f, middleY, width * 0.28f, paint)
                paint.color = navy
                canvas.drawCircle(width * 0.62f, middleY, width * 0.28f, paint)
                canvas.restore()
            }
            XFERMODE -> {
                // A transfer mode mixes what is drawn with what the layer already holds. XOR
                // keeps each shape where it is alone and clears where both are.
                canvas.saveLayer(0f, 0f, width, height, layerPaint)
                paint.xfermode = null
                paint.color = orange
                canvas.drawCircle(width * 0.4f, height * 0.4f, width * 0.28f, paint)
                paint.xfermode = XOR
                paint.color = blue
                canvas.drawRect(width * 0.42f, height * 0.42f, width - pad, height - pad, paint)
                paint.xfermode = null
                canvas.restore()
            }
            BITMAP_MATRIX -> pattern?.let { bitmap ->
                val scale = width * 0.6f / bitmap.width
                matrix.reset()
                matrix.setScale(scale, scale)
                matrix.postSkew(-0.3f, 0f)
                matrix.postTranslate(width * 0.3f, height * 0.3f)
                matrix.postRotate(-12f, middleX, middleY)
                paint.isFilterBitmap = true
                canvas.drawBitmap(bitmap, matrix, paint)
            }
            TEXT_ON_PATH -> canvas.drawTextOnPath("Text that follows a curve", path, 0f, 0f, paint)
            DASH_PATH_EFFECT -> {
                paint.color = ink
                canvas.drawPath(path, paint)
                paint.color = orange
                canvas.drawCircle(middleX, middleY, middleX - pad * 1.5f, paint)
            }
            BLUR_MASK_FILTER -> canvas.drawCircle(middleX, middleY, middleX - pad * 2.5f, paint)
            SHADOW_LAYER -> {
                box.inset(pad, pad)
                canvas.drawRoundRect(box, corner, corner, paint)
            }
        }
    }

    private companion object {
        // The values of app:gfxFeature.
        const val LINEAR_GRADIENT = 0
        const val RADIAL_GRADIENT = 1
        const val SWEEP_GRADIENT = 2
        const val BITMAP_SHADER = 3
        const val CLIP_PATH = 4
        const val SAVE_LAYER_ALPHA = 5
        const val XFERMODE = 6
        const val BITMAP_MATRIX = 7
        const val TEXT_ON_PATH = 8
        const val DASH_PATH_EFFECT = 9
        const val BLUR_MASK_FILTER = 10
        const val SHADOW_LAYER = 11

        val XOR = PorterDuffXfermode(PorterDuff.Mode.XOR)
    }
}
