package io.rrmobile.demo.views.catalog.unstructured

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.os.Bundle
import android.os.Parcelable
import android.os.SystemClock
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.View
import androidx.core.os.BundleCompat
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
import com.google.android.material.R as MaterialR

private const val SUPER_STATE = "super"

/**
 * PLC-V02: a triangle drawn with OpenGL ES 2 on a GLSurfaceView. It turns only while [turning]
 * is on; otherwise the view draws when it has to and waits. The colors come from the theme.
 */
class TriangleSurfaceView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : GLSurfaceView(context, attrs) {

    private val renderer = TriangleRenderer(
        background = context.themeColor(MaterialR.attr.colorSurfaceContainerHigh),
        triangle = context.themeColor(MaterialR.attr.colorTertiary),
    )

    /** Whether the triangle turns: the view draws every frame while it does. */
    var turning = false
        set(value) {
            field = value
            renderer.turning = value
            renderMode = if (value) RENDERMODE_CONTINUOUSLY else RENDERMODE_WHEN_DIRTY
            requestRender()
        }

    init {
        setEGLContextClientVersion(2)
        setRenderer(renderer)
        renderMode = RENDERMODE_WHEN_DIRTY
    }

    override fun onSaveInstanceState(): Parcelable = Bundle().apply {
        putParcelable(SUPER_STATE, super.onSaveInstanceState())
        putFloat("angle", renderer.angle)
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        val bundle = state as? Bundle
        super.onRestoreInstanceState(bundle?.let { BundleCompat.getParcelable(it, SUPER_STATE, Parcelable::class.java) })
        renderer.angle = bundle?.getFloat("angle") ?: 0f
        requestRender()
    }
}

/** Draws one triangle, turned by [angle] degrees, which grows while [turning]. */
private class TriangleRenderer(private val background: Int, private val triangle: Int) : GLSurfaceView.Renderer {

    @Volatile var angle = 0f

    @Volatile var turning = false

    private var lastFrame = 0L
    private var program = 0
    private val matrix = FloatArray(16)
    private val projection = FloatArray(16)
    private val rotation = FloatArray(16)
    private val vertices: FloatBuffer = ByteBuffer.allocateDirect(VERTICES.size * 4)
        .order(ByteOrder.nativeOrder())
        .asFloatBuffer()
        .apply {
            put(VERTICES)
            position(0)
        }

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        GLES20.glClearColor(red(background), green(background), blue(background), 1f)
        program = GLES20.glCreateProgram().also { program ->
            GLES20.glAttachShader(program, shader(GLES20.GL_VERTEX_SHADER, VERTEX_SHADER))
            GLES20.glAttachShader(program, shader(GLES20.GL_FRAGMENT_SHADER, FRAGMENT_SHADER))
            GLES20.glLinkProgram(program)
        }
        lastFrame = SystemClock.uptimeMillis()
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        GLES20.glViewport(0, 0, width, height)
        val ratio = width.toFloat() / height.coerceAtLeast(1)
        Matrix.orthoM(projection, 0, -ratio, ratio, -1f, 1f, -1f, 1f)
    }

    override fun onDrawFrame(gl: GL10?) {
        val now = SystemClock.uptimeMillis()
        // A quarter turn a second, and only while turning.
        if (turning) angle = (angle + (now - lastFrame) * 0.09f) % 360f
        lastFrame = now

        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT)
        GLES20.glUseProgram(program)
        Matrix.setRotateM(rotation, 0, angle, 0f, 0f, 1f)
        Matrix.multiplyMM(matrix, 0, projection, 0, rotation, 0)
        val position = GLES20.glGetAttribLocation(program, "position")
        GLES20.glEnableVertexAttribArray(position)
        GLES20.glVertexAttribPointer(position, 2, GLES20.GL_FLOAT, false, 0, vertices)
        GLES20.glUniformMatrix4fv(GLES20.glGetUniformLocation(program, "matrix"), 1, false, matrix, 0)
        GLES20.glUniform4f(
            GLES20.glGetUniformLocation(program, "color"),
            red(triangle), green(triangle), blue(triangle), 1f,
        )
        GLES20.glDrawArrays(GLES20.GL_TRIANGLES, 0, 3)
        GLES20.glDisableVertexAttribArray(position)
    }

    private fun shader(type: Int, source: String): Int = GLES20.glCreateShader(type).also {
        GLES20.glShaderSource(it, source)
        GLES20.glCompileShader(it)
    }

    private fun red(color: Int) = (color shr 16 and 0xFF) / 255f
    private fun green(color: Int) = (color shr 8 and 0xFF) / 255f
    private fun blue(color: Int) = (color and 0xFF) / 255f

    private companion object {
        val VERTICES = floatArrayOf(0f, 0.7f, -0.6f, -0.45f, 0.6f, -0.45f)

        const val VERTEX_SHADER = """
            uniform mat4 matrix;
            attribute vec4 position;
            void main() { gl_Position = matrix * position; }
        """

        const val FRAGMENT_SHADER = """
            precision mediump float;
            uniform vec4 color;
            void main() { gl_FragColor = color; }
        """
    }
}

/**
 * PLC-V03: a signature pad: a View of the app with nothing but onDraw and touch handling. A
 * stroke follows the finger through the points between two events too. The pad keeps every
 * touch that starts on it, so the page does not scroll while signing.
 */
class SignaturePadView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : View(context, attrs) {

    /** Called with the number of strokes when it changes, and once when it is set. */
    var onStrokes: ((Int) -> Unit)? = null
        set(value) {
            field = value
            value?.invoke(strokes.size)
        }

    private val strokes = ArrayList<FloatArray>()
    private var current = ArrayList<Float>()
    private val path = Path()
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = context.themeColor(MaterialR.attr.colorOnSurface)
        style = Paint.Style.STROKE
        strokeWidth = context.dp(3f)
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }

    fun clear() {
        strokes.clear()
        current = ArrayList()
        invalidate()
        onStrokes?.invoke(0)
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                parent?.requestDisallowInterceptTouchEvent(true)
                current = arrayListOf(event.x, event.y)
            }
            MotionEvent.ACTION_MOVE -> {
                for (step in 0 until event.historySize) {
                    current += event.getHistoricalX(step)
                    current += event.getHistoricalY(step)
                }
                current += event.x
                current += event.y
            }
            MotionEvent.ACTION_UP -> {
                strokes += current.toFloatArray()
                current = ArrayList()
                onStrokes?.invoke(strokes.size)
            }
            MotionEvent.ACTION_CANCEL -> current = ArrayList()
        }
        invalidate()
        return true
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        strokes.forEach { draw(canvas, it) }
        draw(canvas, current.toFloatArray())
    }

    private fun draw(canvas: Canvas, points: FloatArray) {
        if (points.size < 2) return
        path.rewind()
        path.moveTo(points[0], points[1])
        for (index in 2 until points.size step 2) path.lineTo(points[index], points[index + 1])
        if (points.size == 2) path.lineTo(points[0] + 0.1f, points[1])
        canvas.drawPath(path, paint)
    }

    override fun onSaveInstanceState(): Parcelable = Bundle().apply {
        putParcelable(SUPER_STATE, super.onSaveInstanceState())
        putInt("strokes", strokes.size)
        strokes.forEachIndexed { index, points -> putFloatArray("stroke$index", points) }
    }

    override fun onRestoreInstanceState(state: Parcelable?) {
        val bundle = state as? Bundle
        super.onRestoreInstanceState(bundle?.let { BundleCompat.getParcelable(it, SUPER_STATE, Parcelable::class.java) })
        strokes.clear()
        bundle?.let { saved ->
            repeat(saved.getInt("strokes")) { index -> saved.getFloatArray("stroke$index")?.let(strokes::add) }
        }
        invalidate()
        onStrokes?.invoke(strokes.size)
    }
}
