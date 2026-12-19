package io.rrmobile.demo.views.catalog.graphics

import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.SurfaceTexture
import android.graphics.SweepGradient
import android.graphics.drawable.Drawable
import android.graphics.drawable.ShapeDrawable
import android.graphics.drawable.shapes.ArcShape
import android.graphics.drawable.shapes.OvalShape
import android.graphics.drawable.shapes.PathShape
import android.graphics.drawable.shapes.RoundRectShape
import android.graphics.drawable.shapes.Shape
import android.view.Choreographer
import android.view.SurfaceHolder
import android.view.TextureView
import android.view.View
import androidx.core.content.ContextCompat
import com.google.android.material.shape.AbsoluteCornerSize
import com.google.android.material.shape.CornerFamily
import com.google.android.material.shape.CornerSize
import com.google.android.material.shape.MarkerEdgeTreatment
import com.google.android.material.shape.MaterialShapeDrawable
import com.google.android.material.shape.RelativeCornerSize
import com.google.android.material.shape.ShapeAppearanceModel
import com.google.android.material.shape.TriangleEdgeTreatment
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatGfx13Binding
import io.rrmobile.demo.databinding.ViewsCatGfxBinding
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * GFX-11 and GFX-12: the backgrounds that have no XML form. MaterialShapeDrawable and
 * ShapeDrawable are built in code, as apps build them.
 */
internal class ShapesInCode(binding: ViewsCatGfxBinding) : GraphicsPart {

    private val context = binding.root.context
    private val fill = ColorStateList.valueOf(context.themeColor(androidx.appcompat.R.attr.colorPrimary))
    private val rightToLeft = context.resources.configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL

    init {
        val borders = binding.gfx11
        val blue = ContextCompat.getColor(context, R.color.views_cat_gfx_blue)
        borders.gfx11Material.background = MaterialShapeDrawable(
            ShapeAppearanceModel.builder().setAllCorners(CornerFamily.CUT, context.dp(16f)).build(),
        ).apply {
            fillColor = ColorStateList.valueOf(Color.TRANSPARENT)
            setStroke(context.dp(3f), blue)
        }
        borders.gfx11Gradient.background = GradientRingDrawable(
            colors = intArrayOf(
                ContextCompat.getColor(context, R.color.views_cat_gfx_orange),
                ContextCompat.getColor(context, R.color.views_cat_gfx_cream),
                blue,
                ContextCompat.getColor(context, R.color.views_cat_gfx_navy),
                ContextCompat.getColor(context, R.color.views_cat_gfx_orange),
            ),
            width = context.dp(6f),
        )

        val shapes = binding.gfx12
        val half = RelativeCornerSize(0.5f)
        shapes.gfx12Rectangle.background = material(ShapeAppearanceModel())
        shapes.gfx12Rounded16Dp.background = material(corners(CornerFamily.ROUNDED, AbsoluteCornerSize(context.dp(16f))))
        shapes.gfx12Rounded50Percent.background = material(corners(CornerFamily.ROUNDED, half))
        shapes.gfx12Circle.background = material(corners(CornerFamily.ROUNDED, half))
        shapes.gfx12TwoCorners.background = material(twoCorners())
        shapes.gfx12CutCorners.background = material(corners(CornerFamily.CUT, AbsoluteCornerSize(context.dp(18f))))
        shapes.gfx12MixedCorners.background = material(
            ShapeAppearanceModel.builder()
                .setTopLeftCorner(CornerFamily.ROUNDED, context.dp(28f))
                .setTopRightCorner(CornerFamily.CUT, context.dp(28f))
                .setBottomRightCorner(CornerFamily.ROUNDED, context.dp(8f))
                .build(),
        )
        // A notch cut into the top edge, and a point that sticks out of the bottom edge.
        shapes.gfx12TriangleEdge.background = material(
            ShapeAppearanceModel.builder()
                .setAllCorners(CornerFamily.ROUNDED, context.dp(8f))
                .setTopEdge(TriangleEdgeTreatment(context.dp(12f), true))
                .setBottomEdge(TriangleEdgeTreatment(context.dp(12f), false))
                .build(),
        )
        // The marker is made for a circle: it turns the circle's bottom into a point, as the
        // value label of a slider has it. The point is drawn outside the view's bounds.
        shapes.gfx12MarkerEdge.background = material(
            ShapeAppearanceModel.builder()
                .setAllCornerSizes(half)
                .setBottomEdge(MarkerEdgeTreatment(context.dp(28f)))
                .build(),
        )

        val radius = context.dp(16f)
        val hole = context.dp(12f)
        shapes.gfx12RoundRectShape.background = shape(
            RoundRectShape(FloatArray(8) { radius }, RectF(hole, hole, hole, hole), FloatArray(8) { radius / 2 }),
        )
        val triangle = Path().apply {
            moveTo(50f, 0f)
            lineTo(100f, 100f)
            lineTo(0f, 100f)
            close()
        }
        shapes.gfx12PathShape.background = shape(PathShape(triangle, 100f, 100f))
        shapes.gfx12PathShapeTag.background = shape(PathShape(tag(), 100f, 100f))
        shapes.gfx12ArcShape.background = shape(ArcShape(30f, 300f))
        shapes.gfx12OvalShape.background = shape(OvalShape())
    }

    private fun corners(family: Int, size: CornerSize): ShapeAppearanceModel =
        ShapeAppearanceModel.builder().setAllCorners(family, 0f).setAllCornerSizes(size).build()

    private fun material(model: ShapeAppearanceModel): Drawable = MaterialShapeDrawable(model).apply { fillColor = fill }

    private fun shape(shape: Shape): Drawable = ShapeDrawable(shape).apply { paint.color = fill.defaultColor }

    /** Rounded at the top start and the bottom end, so it turns around in right-to-left. */
    private fun twoCorners(): ShapeAppearanceModel {
        val size = context.dp(32f)
        val builder = ShapeAppearanceModel.builder()
        return if (rightToLeft) {
            builder.setTopRightCorner(CornerFamily.ROUNDED, size).setBottomLeftCorner(CornerFamily.ROUNDED, size).build()
        } else {
            builder.setTopLeftCorner(CornerFamily.ROUNDED, size).setBottomRightCorner(CornerFamily.ROUNDED, size).build()
        }
    }

    /** A price tag with its point at the end of the line, in a square of 100 units. */
    private fun tag(): Path = Path().apply {
        if (rightToLeft) {
            moveTo(100f, 0f)
            lineTo(30f, 0f)
            lineTo(0f, 50f)
            lineTo(30f, 100f)
            lineTo(100f, 100f)
        } else {
            moveTo(0f, 0f)
            lineTo(70f, 0f)
            lineTo(100f, 50f)
            lineTo(70f, 100f)
            lineTo(0f, 100f)
        }
        close()
    }
}

/**
 * GFX-11: a border in a gradient. GradientDrawable strokes in one color only, so this drawable
 * of the app draws the line itself: an oval inside its bounds, in colors that go around.
 */
internal class GradientRingDrawable(private val colors: IntArray, private val width: Float) : Drawable() {

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = width
    }
    private val oval = RectF()

    override fun onBoundsChange(bounds: Rect) {
        oval.set(bounds)
        // The line lies inside the edge, like every border of the row.
        oval.inset(width / 2, width / 2)
        paint.shader = SweepGradient(bounds.exactCenterX(), bounds.exactCenterY(), colors, null)
    }

    override fun draw(canvas: Canvas) = canvas.drawOval(oval, paint)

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
}

/**
 * GFX-13: paints into a SurfaceView and a TextureView: a background whose color goes around
 * the color wheel every four seconds, and a bar that crosses it. One frame is always painted,
 * so a surface is never empty. It paints a frame for every frame of the display only while the
 * switch is on and the section is in front.
 */
internal class Surfaces(private val row: ViewsCatGfx13Binding) : GraphicsPart, Choreographer.FrameCallback {

    private val paint = Paint()
    private val hsv = FloatArray(3)

    // How far the animation has run. It starts a quarter into its four seconds, where the bar
    // is in view, and moves on only while frames are painted.
    private var playedNanos = CYCLE_NANOS / 4
    private var lastFrameNanos = 0L
    private var inFront = false
    private var waitingForFrame = false

    init {
        row.gfx13External.holder.addCallback(object : SurfaceHolder.Callback {
            override fun surfaceCreated(holder: SurfaceHolder) = paintSurfaceView()
            override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) = paintSurfaceView()
            override fun surfaceDestroyed(holder: SurfaceHolder) = Unit
        })
        row.gfx13Embedded.surfaceTextureListener = object : TextureView.SurfaceTextureListener {
            override fun onSurfaceTextureAvailable(surface: SurfaceTexture, width: Int, height: Int) = paintTextureView()
            override fun onSurfaceTextureSizeChanged(surface: SurfaceTexture, width: Int, height: Int) = paintTextureView()
            override fun onSurfaceTextureDestroyed(surface: SurfaceTexture): Boolean = true
            override fun onSurfaceTextureUpdated(surface: SurfaceTexture) = Unit
        }
        row.gfx13Running.setOnCheckedChangeListener { _, _ -> askForFrame() }
    }

    override fun resume() {
        inFront = true
        askForFrame()
    }

    override fun pause() {
        inFront = false
        askForFrame()
    }

    override fun destroy() {
        inFront = false
        askForFrame()
    }

    /** Asks for the next display frame while the animation should run, and stops asking when not. */
    private fun askForFrame() {
        val running = inFront && row.gfx13Running.isChecked
        if (running && !waitingForFrame) {
            Choreographer.getInstance().postFrameCallback(this)
            waitingForFrame = true
        } else if (!running) {
            Choreographer.getInstance().removeFrameCallback(this)
            waitingForFrame = false
            lastFrameNanos = 0L
        }
    }

    override fun doFrame(frameTimeNanos: Long) {
        waitingForFrame = false
        if (lastFrameNanos != 0L) playedNanos += frameTimeNanos - lastFrameNanos
        lastFrameNanos = frameTimeNanos
        paintSurfaceView()
        paintTextureView()
        askForFrame()
    }

    private fun paintSurfaceView() {
        val holder = row.gfx13External.holder
        if (!holder.surface.isValid) return
        val canvas = runCatching { holder.lockCanvas() }.getOrNull() ?: return
        paintFrame(canvas)
        runCatching { holder.unlockCanvasAndPost(canvas) }
    }

    private fun paintTextureView() {
        val view = row.gfx13Embedded
        if (!view.isAvailable) return
        val canvas = runCatching { view.lockCanvas() }.getOrNull() ?: return
        paintFrame(canvas)
        runCatching { view.unlockCanvasAndPost(canvas) }
    }

    private fun paintFrame(canvas: Canvas) {
        val phase = (playedNanos % CYCLE_NANOS).toFloat() / CYCLE_NANOS
        hsv[0] = phase * 360f
        hsv[1] = 0.3f
        hsv[2] = 0.92f
        canvas.drawColor(Color.HSVToColor(hsv))
        hsv[0] = (phase * 360f + 180f) % 360f
        hsv[1] = 0.7f
        hsv[2] = 0.45f
        paint.color = Color.HSVToColor(hsv)
        val barWidth = canvas.width / 6f
        val left = (canvas.width + barWidth) * phase - barWidth
        canvas.drawRect(left, 0f, left + barWidth, canvas.height.toFloat(), paint)
    }

    private companion object {
        const val CYCLE_NANOS = 4_000_000_000L
    }
}
