# The recorder does not know Compose: its reader is in io.rrmobile.android:record-compose
# (specs/feature-specs/007-android-views.md, rule 40). The view that hosts a Compose tree is told
# by this class name, to record a placeholder for it in an app without that artifact.
-keepnames class androidx.compose.ui.platform.AndroidComposeView
# The instrumented tests of the recorder and of the uploader build Compose screens, so both
# modules are compiled with the Compose compiler, which marks every class with this annotation
# of Compose's runtime. Nothing loads it. In an app with no Compose, R8 must not stop at it.
-dontwarn androidx.compose.runtime.internal.StabilityInferred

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
-keepnames class com.google.android.material.slider.BaseSlider
-keepnames class com.google.android.material.imageview.ShapeableImageView
-keepnames class com.google.android.material.carousel.MaskableFrameLayout
-keepnames class com.google.android.material.progressindicator.BaseProgressIndicator
-keepnames class androidx.appcompat.widget.AppCompatSeekBar
-keepnames class com.google.android.material.textfield.TextInputLayout
-keepnames class com.google.android.material.appbar.CollapsingToolbarLayout
# What those two layouts draw in code is in fields that are not public, read by name
# (internal/widgets/MaterialLayoutWidget.kt): the helper that draws the label or the title, the lines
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
# internal/widgets/LibraryViews.kt and never loads there.
-dontwarn androidx.appcompat.widget.SwitchCompat
-dontwarn androidx.appcompat.widget.Toolbar
-dontwarn com.google.android.material.appbar.CollapsingToolbarLayout
-dontwarn com.google.android.material.carousel.MaskableFrameLayout
-dontwarn com.google.android.material.checkbox.MaterialCheckBox
-dontwarn com.google.android.material.chip.Chip
-dontwarn com.google.android.material.chip.ChipDrawable
-dontwarn com.google.android.material.imageview.ShapeableImageView
-dontwarn com.google.android.material.internal.CollapsingTextHelper
-dontwarn com.google.android.material.materialswitch.MaterialSwitch
-dontwarn com.google.android.material.shape.CornerSize
-dontwarn com.google.android.material.shape.ShapeAppearanceModel
-dontwarn com.google.android.material.shape.Shapeable
-dontwarn com.google.android.material.slider.Slider
-dontwarn com.google.android.material.textfield.TextInputLayout

# React Native's own views (specs/feature-specs/010-react-native-views.md). The recorder does
# not depend on React Native: it knows these classes by name, up the classes a view extends, and
# reads them through reflection (the folder internal/react). React Native itself keeps only the
# names of its prepared text's two classes. A new name read there needs a rule here: KeepRulesTest
# compares the two.
# Every view of React Native's, told by its package: one it hands out again is a new view (rule 22).
-keepnames class com.facebook.react.** extends android.view.View
-keepclassmembers class com.facebook.react.views.view.ReactViewGroup { java.lang.String getOverflow(); }
# The address of an image, and how it fills its box (rule 18).
-keepclassmembers class com.facebook.react.views.image.ReactImageView { *** imageSource; *** scaleType; }
-keepclassmembers class com.facebook.react.views.imagehelper.ImageSource { java.lang.String getSource(); }
# The prepared layout's Layout is found by its type, and the offset, the line limit and the
# justification by name.
-keepnames class com.facebook.react.views.text.PreparedLayout
-keepclassmembers class com.facebook.react.views.text.PreparedLayoutTextView { java.lang.CharSequence getText(); *** getOverflow(); }
-keepclassmembers class com.facebook.react.views.text.PreparedLayout { <fields>; }
# The spans of a text, told by their package: a part that can be pressed is no link. The two that
# draw a line keep its color and style in fields found by their types (rule 24).
-keepnames class com.facebook.react.views.text.internal.span.**
-keepclassmembers class com.facebook.react.views.text.internal.span.ReactUnderlineSpan { <fields>; }
-keepclassmembers class com.facebook.react.views.text.internal.span.ReactStrikethroughSpan { <fields>; }
# A box shadow (rule 25).
-keepnames class com.facebook.react.uimanager.drawable.OutsetBoxShadowDrawable
-keepclassmembers class com.facebook.react.uimanager.drawable.OutsetBoxShadowDrawable {
    int shadowColor;
    float offsetX;
    float offsetY;
    float blurRadius;
    float spread;
}
# Libraries React Native apps draw with (rules 27 to 33 of the same spec). react-native-svg keeps
# its names itself. expo-image keeps an image's sources in the view around it, and the two gradient
# views keep what the app gave them in fields read by name.
-keepnames class expo.modules.image.ExpoImageView
-keepclassmembers class expo.modules.image.ExpoImageView { boolean isPlaceholder; }
-keepnames class expo.modules.image.ExpoImageViewWrapper
-keepclassmembers class expo.modules.image.ExpoImageViewWrapper { *** sources; }
-keepclassmembers class expo.modules.image.records.** { *** getUri(); }
-keepnames class com.BV.LinearGradient.LinearGradientView
-keepclassmembers class com.BV.LinearGradient.LinearGradientView { <fields>; }
-keepnames class expo.modules.lineargradient.LinearGradientView
-keepclassmembers class expo.modules.lineargradient.LinearGradientView { <fields>; }

# The view that shows Flutter, which is a placeholder while the Flutter SDK has not joined
# (specs/feature-specs/012-flutter-on-android-and-ios.md, rule 10).
-keepnames class io.flutter.embedding.android.FlutterView
