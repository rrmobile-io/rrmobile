package io.rrmobile.android.compose.internal.style

import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.GraphicsLayerScope
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.RenderEffect
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.TransformOrigin

/** Receives what a `graphicsLayer { }` block sets. */
internal class LayerProbe(
    override val density: Float,
    override val fontScale: Float,
    override var size: Size,
) : GraphicsLayerScope {
    override var scaleX = 1f
    override var scaleY = 1f
    override var alpha = 1f
    override var translationX = 0f
    override var translationY = 0f
    override var shadowElevation = 0f
    override var ambientShadowColor = Color.Black
    override var spotShadowColor = Color.Black
    override var rotationX = 0f
    override var rotationY = 0f
    override var rotationZ = 0f
    override var cameraDistance = 8f
    override var transformOrigin = TransformOrigin.Center
    override var shape: Shape = RectangleShape
    override var clip = false
    override var renderEffect: RenderEffect? = null
    override var blendMode: BlendMode = BlendMode.SrcOver
    override var colorFilter: ColorFilter? = null
    override var compositingStrategy: CompositingStrategy = CompositingStrategy.Auto
}
