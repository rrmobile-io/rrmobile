package io.rrmobile.android.internal.views

import android.view.View
import android.webkit.WebView
import io.rrmobile.android.internal.Toolkits
import io.rrmobile.android.internal.drawing.ViewDrawingReader
import io.rrmobile.android.internal.react.ReactGradients
import io.rrmobile.android.internal.react.ReactNativeViews
import io.rrmobile.android.internal.react.ReactSvgDrawings

/**
 * What a view's class says about it where the recorder must not depend on the class: a library's
 * class is known by its name, up the classes it extends (feature spec 007, rule 41). The answer
 * for a class never changes, so it is worked out once.
 */
internal class ViewTraits {
    private val known = HashMap<Class<*>, Int>()

    fun of(view: View): Int = known.getOrPut(view.javaClass) { read(view.javaClass) }

    private fun read(type: Class<*>): Int {
        val declarer = ViewDrawingReader.declarer(type)
        var traits = if (declarer != null) DRAWS else 0
        // AppCompat's seek bar draws what Android's draws, and its tick marks.
        if (declarer != null && declarer.name == "androidx.appcompat.widget.AppCompatSeekBar") traits = traits or DRAWS_AS_ANDROID
        var current: Class<*>? = type
        while (current != null && current != View::class.java) {
            val name = current.name
            when {
                name == "android.widget.ScrollView" || name == "androidx.core.widget.NestedScrollView" -> traits = traits or SCROLLS_DOWN

                name == "android.widget.HorizontalScrollView" -> traits = traits or SCROLLS_ACROSS

                name == "androidx.recyclerview.widget.RecyclerView" || name == "android.widget.AbsListView" -> traits = traits or LAZY

                name == "android.webkit.WebView" -> traits = traits or WEB

                name == "androidx.camera.view.PreviewView" -> traits = traits or CAMERA

                name.endsWith(".MapView") -> traits = traits or MAP

                name == "android.view.SurfaceView" || name == "android.view.TextureView" -> traits = traits or VIDEO

                name.endsWith("SearchView\$SearchAutoComplete") -> traits = traits or SEARCH

                name == "androidx.appcompat.widget.SwitchCompat" -> traits = traits or SWITCH

                name == "com.google.android.material.materialswitch.MaterialSwitch" -> traits = traits or MATERIAL_SWITCH

                name == "com.google.android.material.checkbox.MaterialCheckBox" -> traits = traits or MATERIAL_CHECK

                name == "com.google.android.material.chip.Chip" -> traits = traits or CHIP

                name == "com.google.android.material.slider.Slider" -> traits = traits or SLIDER

                name == "com.google.android.material.slider.BaseSlider" -> traits = traits or ANY_SLIDER

                name == "com.google.android.material.progressindicator.BaseProgressIndicator" -> traits = traits or INDICATOR

                name == "com.google.android.material.textfield.TextInputLayout" -> traits = traits or TEXT_FIELD

                name == "com.google.android.material.appbar.CollapsingToolbarLayout" -> traits = traits or COLLAPSING

                name == "com.google.android.material.imageview.ShapeableImageView" ||
                    name == "com.google.android.material.carousel.MaskableFrameLayout" -> traits = traits or SHAPED

                // React Native's own views (feature spec 010, rule 1).
                name == ReactNativeViews.PREPARED_TEXT -> traits = traits or REACT_TEXT

                name == ReactNativeViews.VIEW_GROUP -> traits = traits or REACT_GROUP

                name == ReactNativeViews.IMAGE -> traits = traits or REACT_IMAGE

                name == ReactNativeViews.EXPO_IMAGE -> traits = traits or EXPO_IMAGE

                name == ReactSvgDrawings.SVG -> traits = traits or REACT_SVG

                name in ReactGradients.VIEWS -> traits = traits or REACT_GRADIENT

                // The view that hosts a Compose tree, told by name: the recorder does not know Compose.
                name == Toolkits.COMPOSE_VIEW -> traits = traits or COMPOSE
            }
            if (name.startsWith(ReactNativeViews.PACKAGE)) traits = traits or REACT
            current = current.superclass
        }
        return traits
    }

    companion object {
        /** Lays its content out whole and moves it up and down by its scroll position (rule 31). */
        const val SCROLLS_DOWN = 1

        /** The same, from side to side. */
        const val SCROLLS_ACROSS = 2

        /** Makes its items as they come into view (rule 32). */
        const val LAZY = 4

        /** Content with no structure (rule 33). */
        const val WEB = 8
        const val CAMERA = 16
        const val MAP = 32
        const val VIDEO = 64

        /** The text field of a `SearchView` (rule 22). */
        const val SEARCH = 128

        /** AppCompat's switch, and so Material's two (rule 24). */
        const val SWITCH = 256

        /** Material's own switch, check box, chip and one-thumb slider (rules 24 and 25). */
        const val MATERIAL_SWITCH = 512
        const val MATERIAL_CHECK = 1024
        const val CHIP = 2048
        const val SLIDER = 4096

        /** Material's text field and collapsing toolbar, which draw a text in code (rule 30). */
        const val TEXT_FIELD = 8192
        const val COLLAPSING = 16384

        /** Has drawing code of its own that the recorder runs (rule 29). */
        const val DRAWS = 32768

        /** A bar whose drawing code draws what Android's own draws: read from its drawables (rule 25). */
        const val DRAWS_AS_ANDROID = 65536

        /** One of Material's progress indicators, which draw themselves in code (rule 25). */
        const val INDICATOR = 131072

        /** Any of Material's sliders, a `RangeSlider` included: an input whatever it is recorded as. */
        const val ANY_SLIDER = 262144

        /** A Material view that cuts what it shows to its shape: `ShapeableImageView` and the carousel's `MaskableFrameLayout` (rule 9). */
        const val SHAPED = 524288

        /** A view of React Native's own, or one that extends one: it has a React tag as its `id` (feature spec 010, rule 21). */
        const val REACT = 1 shl 20

        /** React Native's text view of 0.89, `PreparedLayoutTextView`, which draws its text itself (feature spec 010, rule 5). */
        const val REACT_TEXT = 1 shl 21

        /** React Native's `ReactViewGroup`, which clips its children by its overflow (feature spec 010, rule 17). */
        const val REACT_GROUP = 1 shl 22

        /** React Native's `ReactImageView`, whose pictures are not read (feature spec 010, rule 18). */
        const val REACT_IMAGE = 1 shl 23

        /** expo-image's `ExpoImageView`, an `ImageView` whose source the view around it keeps (feature spec 010, rule 27). */
        const val EXPO_IMAGE = 1 shl 24

        /** Hosts a Compose tree: a placeholder in an app without the artifact `record-compose` (rule 40). */
        const val COMPOSE = 1 shl 25

        /** The view of an `<Svg>` of react-native-svg (feature spec 010, rule 29). */
        const val REACT_SVG = 1 shl 26

        /** The gradient view of a library for React Native (feature spec 010, rule 32). */
        const val REACT_GRADIENT = 1 shl 27
    }
}
