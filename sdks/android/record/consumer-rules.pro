# The recorder reads the style of a view from private fields of Compose's
# modifier and brush classes, by class name and field name
# (internal/StyleReader.kt and internal/TextReader.kt). These rules keep those
# names when the app is shrunk with R8. Tried against a release build shrunk by R8 in
# full mode, with Compose 1.13.1: the recording was the same as the unshrunk build's.
-keepnames class androidx.compose.foundation.BackgroundElement
-keepclassmembers class androidx.compose.foundation.BackgroundElement { <fields>; }
-keepnames class androidx.compose.foundation.BorderModifierNodeElement
-keepclassmembers class androidx.compose.foundation.BorderModifierNodeElement { <fields>; }
-keepnames class androidx.compose.ui.graphics.GraphicsLayerElement
-keepclassmembers class androidx.compose.ui.graphics.GraphicsLayerElement { <fields>; }
-keepnames class androidx.compose.ui.graphics.BlockGraphicsLayerElement
-keepclassmembers class androidx.compose.ui.graphics.BlockGraphicsLayerElement { <fields>; }
-keepnames class androidx.compose.ui.draw.ShadowGraphicsLayerElement
-keepclassmembers class androidx.compose.ui.draw.ShadowGraphicsLayerElement { <fields>; }
-keepnames class androidx.compose.ui.graphics.SolidColor
-keepclassmembers class androidx.compose.ui.graphics.SolidColor { <fields>; }
# A layout modifier the recorder does not know may place what is inside it in a graphics layer,
# as Material's carousel parallax does to clip its items: the layer's block is kept by the box.
-keepclassmembers class androidx.compose.ui.node.NodeCoordinator { kotlin.jvm.functions.Function1 layerBlock; }
# Inside a progress indicator the recorder runs a library's own drawing node, such as Material's
# wavy indicators: it walks a view's modifier nodes, the delegates a node hands its drawing to, and
# builds a cache node's drawing again from its block.
-keepclassmembers class androidx.compose.ui.node.LayoutNode { androidx.compose.ui.node.NodeChain nodes; }
-keepclassmembers class androidx.compose.ui.node.NodeChain { androidx.compose.ui.Modifier$Node head; androidx.compose.ui.Modifier$Node tail; }
-keepclassmembers class androidx.compose.ui.Modifier$Node { androidx.compose.ui.Modifier$Node child; }
-keepclassmembers class androidx.compose.ui.node.DelegatingNode { androidx.compose.ui.Modifier$Node delegate; }
-keepnames class androidx.compose.ui.draw.CacheDrawModifierNodeImpl
-keepclassmembers class androidx.compose.ui.draw.CacheDrawModifierNodeImpl { kotlin.jvm.functions.Function1 block; }
-keepnames class androidx.compose.ui.graphics.LinearGradient
-keepclassmembers class androidx.compose.ui.graphics.LinearGradient { <fields>; }
-keepnames class androidx.compose.ui.graphics.RadialGradient
-keepclassmembers class androidx.compose.ui.graphics.RadialGradient { <fields>; }
-keepclassmembers class androidx.compose.ui.graphics.SweepGradient { <fields>; }
-keepclassmembers class androidx.compose.foundation.text.modifiers.TextStringSimpleElement { <fields>; }
-keepclassmembers class androidx.compose.foundation.text.modifiers.TextAnnotatedStringElement { <fields>; }
# A text that is sized to fit its box: the size Compose chose is in the layout its node keeps.
# Tried in a release build shrunk by R8: with these five rules the size is recorded, without
# them the text keeps the size in its style.
-keepclassmembers class androidx.compose.foundation.text.modifiers.SelectableTextAnnotatedStringElement { <fields>; }
-keepclassmembers class androidx.compose.ui.node.LayoutModifierNodeCoordinator { <fields>; }
-keepclassmembers class androidx.compose.foundation.text.modifiers.TextAnnotatedStringNode { <fields>; }
-keepclassmembers class androidx.compose.foundation.text.modifiers.SelectableTextAnnotatedStringNode { <fields>; }
-keepclassmembers class androidx.compose.foundation.text.modifiers.MultiParagraphLayoutCache { <fields>; }
# A text the device cut short: the text as shown is in the platform's own layout of it, which
# the text's node keeps, and so is whether the text is larger than its box. Tried in the same way:
# without these six rules a cut-off text is recorded in full.
-keepclassmembers class androidx.compose.foundation.text.modifiers.TextStringSimpleNode { <fields>; }
-keepclassmembers class androidx.compose.foundation.text.modifiers.ParagraphLayoutCache { <fields>; }
-keepclassmembers class androidx.compose.ui.text.MultiParagraph { <fields>; }
-keepclassmembers class androidx.compose.ui.text.ParagraphInfo { <fields>; }
-keepclassmembers class androidx.compose.ui.text.AndroidParagraph { <fields>; }
-keepclassmembers class androidx.compose.ui.text.android.TextLayout { <fields>; }

# Vector drawings (specs/features/001-vector-drawings.md): the groups and paths a VectorPainter
# draws, the drawing's own size and tint, and whether it mirrors itself, are in these fields.
-keepclassmembers class androidx.compose.ui.graphics.vector.VectorPainter { <fields>; }
-keepclassmembers class androidx.compose.ui.graphics.vector.VectorComponent { <fields>; }
-keepclassmembers class androidx.compose.ui.graphics.vector.GroupComponent { <fields>; }
-keepclassmembers class androidx.compose.ui.graphics.vector.PathComponent { <fields>; }

# The scrolling box of verticalScroll and horizontalScroll, images, and drawing modifiers.
# A drawing modifier keeps its drawing code in a field (specs/features/003-drawings-made-in-code.md).
-keepnames class androidx.compose.foundation.ScrollingLayoutElement
-keepclassmembers class androidx.compose.foundation.ScrollingLayoutElement { <fields>; }
-keepnames class androidx.compose.ui.draw.PainterElement
-keepclassmembers class androidx.compose.ui.draw.PainterElement { <fields>; }
-keepnames class androidx.compose.ui.draw.DrawBehindElement
-keepclassmembers class androidx.compose.ui.draw.DrawBehindElement { <fields>; }
-keepnames class androidx.compose.ui.draw.DrawWithCacheElement
-keepclassmembers class androidx.compose.ui.draw.DrawWithCacheElement { <fields>; }
# drawWithCache: its build block runs again on a cache scope the recorder makes, and the
# drawing code it returns is in a field of the result.
-keepclassmembers class androidx.compose.ui.draw.CacheDrawScope { <init>(); <fields>; }
-keepclassmembers class androidx.compose.ui.draw.DrawResult { <fields>; }
-keepnames class androidx.compose.ui.draw.DrawWithContentElement
-keepclassmembers class androidx.compose.ui.draw.DrawWithContentElement { <fields>; }

# The recorder is built against Compose and does not bring it into an app
# (specs/feature-specs/007-android-views.md, rule 40). In an app with no Compose, R8 must not
# stop at the Compose classes the recorder names and never loads there.
-dontwarn androidx.compose.**
# Whether the app has Compose is found out by looking this class up by name.
-keepnames class androidx.compose.ui.platform.AndroidComposeView

# Android Views (specs/feature-specs/007-android-views.md, rules 41 and 42). The recorder does
# not depend on AndroidX's view libraries, AppCompat or Material Components: it knows these
# classes by name, up the classes a view or a drawable extends, so the names must stay.
# Content with no structure: a placeholder that is labelled by class name.
-keepnames class androidx.camera.view.PreviewView
-keepnames class **.MapView
# Views that scroll their content, and lists that make their items as they come into view.
-keepnames class androidx.core.widget.NestedScrollView
-keepnames class androidx.recyclerview.widget.RecyclerView
# The text field of AppCompat's SearchView is a search input.
-keepnames class androidx.appcompat.widget.SearchView$SearchAutoComplete
# Pictures, which are never drawn or read for their pixels.
-keepnames class androidx.vectordrawable.graphics.drawable.VectorDrawableCompat
-keepnames class androidx.vectordrawable.graphics.drawable.AnimatedVectorDrawableCompat
# AppCompat's wrapper drawable is opened to read the drawable inside it, by its getDrawable().
-keepnames class androidx.appcompat.graphics.drawable.DrawableWrapperCompat
-keepclassmembers class androidx.appcompat.graphics.drawable.DrawableWrapperCompat { android.graphics.drawable.Drawable getDrawable(); }
# Controls and the two layouts of Material that draw a text in code (rules 24 to 30) are told by
# class name in the same way.
-keepnames class androidx.appcompat.widget.SwitchCompat
-keepnames class com.google.android.material.materialswitch.MaterialSwitch
-keepnames class com.google.android.material.checkbox.MaterialCheckBox
-keepnames class com.google.android.material.chip.Chip
-keepnames class com.google.android.material.slider.Slider
-keepnames class com.google.android.material.progressindicator.BaseProgressIndicator
-keepnames class androidx.appcompat.widget.AppCompatSeekBar
-keepnames class com.google.android.material.textfield.TextInputLayout
-keepnames class com.google.android.material.appbar.CollapsingToolbarLayout
# What those two layouts draw in code is in fields that are not public, read by name
# (internal/MaterialLayoutWidget.kt): the helper that draws the label or the title, the lines
# under a filled text field, how much of the scrim shows and whether the title is drawn. The
# title's helper had another name before Material 1.13. Tried in a release build shrunk by R8 in
# full mode, with Material 1.14.0: with these rules the label, the line, the title and the scrim
# are recorded as in the unshrunk build, and without them they are left out.
-keepclassmembers class com.google.android.material.textfield.TextInputLayout {
    com.google.android.material.internal.CollapsingTextHelper collapsingTextHelper;
    com.google.android.material.shape.MaterialShapeDrawable boxUnderlineDefault;
    com.google.android.material.shape.MaterialShapeDrawable boxUnderlineFocused;
}
-keepclassmembers class com.google.android.material.appbar.CollapsingToolbarLayout {
    com.google.android.material.internal.CollapsingTextHelper collapsingTitleHelper;
    com.google.android.material.internal.CollapsingTextHelper collapsingSubtitleHelper;
    com.google.android.material.internal.CollapsingTextHelper collapsingTextHelper;
    boolean drawCollapsingTitle;
    int scrimAlpha;
}
# The recorder is built against AppCompat and Material Components and brings neither (rule 41).
# In an app without them, R8 must not stop at the classes the recorder names in
# internal/LibraryViews.kt and never loads there.
-dontwarn androidx.appcompat.widget.SwitchCompat
-dontwarn androidx.appcompat.widget.Toolbar
-dontwarn com.google.android.material.appbar.CollapsingToolbarLayout
-dontwarn com.google.android.material.checkbox.MaterialCheckBox
-dontwarn com.google.android.material.chip.Chip
-dontwarn com.google.android.material.internal.CollapsingTextHelper
-dontwarn com.google.android.material.materialswitch.MaterialSwitch
-dontwarn com.google.android.material.slider.Slider
-dontwarn com.google.android.material.textfield.TextInputLayout
# The keyboard type of a text field. The modifier is found by these field names.
-keepclassmembers class androidx.compose.foundation.text.input.internal.CoreTextFieldSemanticsModifier { <fields>; }
-keepclassmembers class androidx.compose.foundation.text.input.internal.TextFieldDecoratorModifier { <fields>; }
-keepclassmembers class androidx.compose.foundation.text.KeyboardOptions { <fields>; }

# React Native's own views (specs/feature-specs/010-react-native-views.md). The recorder does
# not depend on React Native: it knows these classes by name, up the classes a view extends, and
# reads them through reflection (internal/ReactNativeViews.kt). React Native keeps the names of
# its text view and of its prepared layout itself; these rules keep the rest. The prepared layout's
# Layout is found by its type, and the offset, the line limit and the justification by name.
-keepnames class com.facebook.react.views.view.ReactViewGroup
-keepclassmembers class com.facebook.react.views.view.ReactViewGroup { java.lang.String getOverflow(); }
-keepnames class com.facebook.react.views.image.ReactImageView
-keepclassmembers class com.facebook.react.views.text.PreparedLayoutTextView { java.lang.CharSequence getText(); *** getOverflow(); }
-keepclassmembers class com.facebook.react.views.text.PreparedLayout { <fields>; }
