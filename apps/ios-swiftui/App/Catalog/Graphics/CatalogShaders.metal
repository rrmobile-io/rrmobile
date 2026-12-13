#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>

using namespace metal;

// The shaders of catalog row GFX-52 (SwiftUI shader effects).
//
// This file is left out of the app target (see the exception set in the project file), because
// Xcode 26 compiles Metal files only when its Metal Toolchain component is installed. Without
// the file the app still builds, and row GFX-52 says that its shaders are missing.

// colorEffect: paints diagonal stripes over the view, keeping its shape.
[[ stitchable ]] half4 catalogStripes(float2 position, half4 color, float width, half4 stripe) {
    float band = fmod(position.x + position.y, width * 2.0);
    if (band < width) {
        return color;
    }
    return mix(color, stripe * color.a, 0.55h);
}

// distortionEffect: moves every pixel up or down along a sine wave.
[[ stitchable ]] float2 catalogWave(float2 position, float amplitude, float length) {
    return float2(position.x, position.y + sin(position.x / length * 6.2831853) * amplitude);
}

// layerEffect: reads the view's own pixels and shows them as large squares.
[[ stitchable ]] half4 catalogPixellate(float2 position, SwiftUI::Layer layer, float size) {
    float side = max(size, 1.0);
    float2 center = (floor(position / side) + 0.5) * side;
    return layer.sample(center);
}
