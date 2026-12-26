package io.rrmobile.android.internal.drawing

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.NinePatch
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Picture
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Region
import io.rrmobile.android.internal.RRMobileInternalApi
import io.rrmobile.android.internal.RecordingCanvas

/**
 * The calls of a canvas that [RecordingCanvas] has no code of its own for: the short and the
 * older forms of a call, each handed on to the one form that is written down, and everything
 * that is not recorded, such as pixels, which is only noted as left out.
 */
@RRMobileInternalApi
public abstract class BaseCanvas : Canvas() {
    /** Something was drawn that is not recorded. */
    internal var leftOut = false

    /** Notes that something was drawn that is not recorded. */
    public fun leaveOut() {
        leftOut = true
    }

    // ---- Other forms of a call ----

    override fun saveLayer(
        bounds: RectF?,
        paint: Paint?,
    ): Int = saveLayer(0f, 0f, 0f, 0f, paint)

    override fun saveLayerAlpha(
        bounds: RectF?,
        alpha: Int,
    ): Int = saveLayerAlpha(0f, 0f, 0f, 0f, alpha)

    // The older ways to open a layer, which views written long ago still use. Without these the
    // layer would be opened on the canvas underneath, and never closed there.

    @Deprecated("Deprecated in Java")
    override fun saveLayer(
        bounds: RectF?,
        paint: Paint?,
        saveFlags: Int,
    ): Int = saveLayer(0f, 0f, 0f, 0f, paint)

    @Deprecated("Deprecated in Java")
    override fun saveLayer(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        paint: Paint?,
        saveFlags: Int,
    ): Int = saveLayer(left, top, right, bottom, paint)

    @Deprecated("Deprecated in Java")
    override fun saveLayerAlpha(
        bounds: RectF?,
        alpha: Int,
        saveFlags: Int,
    ): Int = saveLayerAlpha(0f, 0f, 0f, 0f, alpha)

    @Deprecated("Deprecated in Java")
    override fun saveLayerAlpha(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        alpha: Int,
        saveFlags: Int,
    ): Int = saveLayerAlpha(left, top, right, bottom, alpha)

    @Deprecated("Deprecated in Java")
    override fun clipRect(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        op: Region.Op,
    ): Boolean {
        // Cutting a hole out is not recorded: everything stays.
        if (op == Region.Op.INTERSECT) clipRect(left, top, right, bottom)
        return true
    }

    override fun clipRect(rect: RectF): Boolean = clipRect(rect.left, rect.top, rect.right, rect.bottom)

    override fun clipRect(rect: Rect): Boolean =
        clipRect(rect.left.toFloat(), rect.top.toFloat(), rect.right.toFloat(), rect.bottom.toFloat())

    override fun clipRect(
        left: Int,
        top: Int,
        right: Int,
        bottom: Int,
    ): Boolean = clipRect(left.toFloat(), top.toFloat(), right.toFloat(), bottom.toFloat())

    @Deprecated("Deprecated in Java")
    override fun clipPath(
        path: Path,
        op: Region.Op,
    ): Boolean {
        if (op == Region.Op.INTERSECT) clipPath(path)
        return true
    }

    override fun drawRect(
        rect: RectF,
        paint: Paint,
    ): Unit = drawRect(rect.left, rect.top, rect.right, rect.bottom, paint)

    override fun drawRect(
        rect: Rect,
        paint: Paint,
    ): Unit = drawRect(rect.left.toFloat(), rect.top.toFloat(), rect.right.toFloat(), rect.bottom.toFloat(), paint)

    override fun drawRoundRect(
        rect: RectF,
        rx: Float,
        ry: Float,
        paint: Paint,
    ): Unit = drawRoundRect(rect.left, rect.top, rect.right, rect.bottom, rx, ry, paint)

    override fun drawOval(
        oval: RectF,
        paint: Paint,
    ): Unit = drawOval(oval.left, oval.top, oval.right, oval.bottom, paint)

    override fun drawCircle(
        cx: Float,
        cy: Float,
        radius: Float,
        paint: Paint,
    ): Unit = drawOval(cx - radius, cy - radius, cx + radius, cy + radius, paint)

    override fun drawArc(
        oval: RectF,
        startAngle: Float,
        sweepAngle: Float,
        useCenter: Boolean,
        paint: Paint,
    ): Unit = drawArc(oval.left, oval.top, oval.right, oval.bottom, startAngle, sweepAngle, useCenter, paint)

    override fun drawLines(
        pts: FloatArray,
        paint: Paint,
    ): Unit = drawLines(pts, 0, pts.size, paint)

    override fun drawPoints(
        pts: FloatArray,
        paint: Paint,
    ): Unit = drawPoints(pts, 0, pts.size, paint)

    override fun drawARGB(
        a: Int,
        r: Int,
        g: Int,
        b: Int,
    ): Unit = drawColor(Color.argb(a, r, g, b))

    override fun drawRGB(
        r: Int,
        g: Int,
        b: Int,
    ): Unit = drawColor(Color.rgb(r, g, b))

    // ---- What is not recorded ----

    override fun drawBitmap(
        bitmap: Bitmap,
        left: Float,
        top: Float,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawBitmap(
        bitmap: Bitmap,
        src: Rect?,
        dst: RectF,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawBitmap(
        bitmap: Bitmap,
        src: Rect?,
        dst: Rect,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawBitmap(
        bitmap: Bitmap,
        matrix: Matrix,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawBitmapMesh(
        bitmap: Bitmap,
        meshWidth: Int,
        meshHeight: Int,
        verts: FloatArray,
        vertOffset: Int,
        colors: IntArray?,
        colorOffset: Int,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawPatch(
        patch: NinePatch,
        dst: Rect,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawPatch(
        patch: NinePatch,
        dst: RectF,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawPicture(picture: Picture) {
        leftOut = true
    }

    override fun drawPicture(
        picture: Picture,
        dst: RectF,
    ) {
        leftOut = true
    }

    override fun drawPicture(
        picture: Picture,
        dst: Rect,
    ) {
        leftOut = true
    }

    override fun drawDoubleRoundRect(
        outer: RectF,
        outerRx: Float,
        outerRy: Float,
        inner: RectF,
        innerRx: Float,
        innerRy: Float,
        paint: Paint,
    ) {
        leftOut = true
    }

    override fun drawDoubleRoundRect(
        outer: RectF,
        outerRadii: FloatArray,
        inner: RectF,
        innerRadii: FloatArray,
        paint: Paint,
    ) {
        leftOut = true
    }

    override fun drawVertices(
        mode: VertexMode,
        vertexCount: Int,
        verts: FloatArray,
        vertOffset: Int,
        texs: FloatArray?,
        texOffset: Int,
        colors: IntArray?,
        colorOffset: Int,
        indices: ShortArray?,
        indexOffset: Int,
        indexCount: Int,
        paint: Paint,
    ) {
        leftOut = true
    }
}
