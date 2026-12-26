package io.rrmobile.android

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.RectF
import android.graphics.drawable.ColorDrawable
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.appcompat.widget.Toolbar
import androidx.coordinatorlayout.widget.CoordinatorLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.android.material.appbar.AppBarLayout
import com.google.android.material.appbar.CollapsingToolbarLayout
import com.google.android.material.carousel.MaskableFrameLayout
import com.google.android.material.imageview.ShapeableImageView
import com.google.android.material.shape.CornerFamily
import com.google.android.material.shape.ShapeAppearanceModel
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * What Material's text field and collapsing toolbar draw in code (feature spec 007, rule 30):
 * the label and the line of a `TextInputLayout`, the title and the scrim of a
 * `CollapsingToolbarLayout`.
 */
@RunWith(AndroidJUnit4::class)
class ViewsMaterialTest : ViewsRecorderTest() {
    private fun field(
        context: Context,
        name: String,
        label: String?,
        value: String = "",
        style: Int = com.google.android.material.R.attr.textInputFilledStyle,
    ): TextInputLayout {
        val field = TextInputLayout(context, null, style)
        field.hint = label
        val editor = TextInputEditText(field.context)
        editor.setText(value)
        field.addView(editor)
        editor.rrIdentifier("${name}_editor")
        return field.named(name)
    }

    /** The label of the field named [name]: the one text the field holds beside its editor. */
    private fun List<Map<*, *>>.label(name: String): Map<*, *> = children(tagged(name)).single { it["type"] == "text" }

    private fun Map<*, *>.fontSize(): Float = (style()["fontSize"] as? Number)?.toFloat() ?: 14f

    @Test
    fun aShapedViewCutsWhatItShowsToItsShape() {
        showView { context ->
            fun corners(dp: Float) = ShapeAppearanceModel.builder().setAllCorners(CornerFamily.ROUNDED, px(dp).toFloat()).build()
            column(
                context,
                // A picture cut to rounded corners, with an outline along them inside its padding.
                ShapeableImageView(context).named("rounded").also {
                    it.layoutParams = ViewGroup.LayoutParams(px(80f), px(60f))
                    it.setImageDrawable(ColorDrawable(Color.BLUE))
                    it.scaleType = android.widget.ImageView.ScaleType.FIT_XY
                    it.shapeAppearanceModel = corners(12f)
                    it.setPadding(px(2f), px(2f), px(2f), px(2f))
                    it.strokeWidth = px(4f).toFloat()
                    it.strokeColor = ColorStateList.valueOf(Color.RED)
                },
                // A carousel's item cuts its children to its mask.
                MaskableFrameLayout(context).named("item").also {
                    it.layoutParams = ViewGroup.LayoutParams(px(120f), px(80f))
                    it.shapeAppearanceModel = corners(16f)
                    it.addView(box(context, "inside", Color.GREEN, 120f, 80f))
                    it.setMaskRectF(RectF(px(20f).toFloat(), 0f, px(100f).toFloat(), px(80f).toFloat()))
                },
            )
        }
        val all = recorded("views-material-shapes")

        fun Map<*, *>.styled(key: String) = (style()[key] as Number).toFloat()

        // Each length as the views have it, in whole pixels, in points.
        fun pt(dp: Float) = px(dp) / density
        val rounded = all.tagged("rounded")
        val (shape, outline) = children(rounded)
        assertEquals(true, shape.style()["clip"])
        assertEquals(pt(12f), shape.styled("borderRadius"), 0.1f)
        assertEquals(pt(2f), shape.float("x"), 0.1f)
        assertEquals(pt(80f) - 2 * pt(2f), shape.float("width"), 0.1f)
        // The picture, a plain color here, is inside the shape.
        assertEquals("#0000ff", children(shape).single().style()["backgroundColor"])
        // The outline is centered on the shape's edge.
        assertEquals(pt(4f), outline.styled("borderWidth"), 0.1f)
        assertEquals("#ff0000", outline.style()["borderColor"])
        assertEquals(pt(2f) - pt(4f) / 2, outline.float("x"), 0.1f)
        assertEquals(pt(80f) - 2 * pt(2f) + pt(4f), outline.float("width"), 0.1f)
        assertEquals(pt(12f) + pt(4f) / 2, outline.styled("borderRadius"), 0.1f)

        val mask = children(all.tagged("item")).single()
        assertEquals(true, mask.style()["clip"])
        assertEquals(pt(20f), mask.float("x"), 0.1f)
        assertEquals(pt(100f) - pt(20f), mask.float("width"), 0.1f)
        assertEquals(pt(16f), mask.styled("borderRadius"), 0.1f)
        // The child keeps its place on the screen: it moves left in the mask by as much as the mask moved right.
        assertEquals(-pt(20f), children(mask).single().float("x"), 0.1f)
        assertReplayMatches("views-material-shapes")
    }

    @Test
    fun theLabelOfATextField() {
        val made =
            showView { context ->
                column(
                    context,
                    field(context, "empty", "Email"),
                    field(context, "filled", "Name", "Ada"),
                    field(context, "outlined", "City", "Paris", com.google.android.material.R.attr.textInputOutlinedStyle),
                    field(context, "plain", null, "No label"),
                )
            }
        val all = recorded("views-material-field", RecordOptions { maskAllInputs = false })
        val json = events[1].toJson()

        // The label of an empty field is where the text will be, as large as a text.
        val empty = all.label("empty")
        assertEquals("Email", empty["text"])
        assertEquals(16f, empty.fontSize(), 0.5f)
        val editor = all.tagged("empty_editor")
        val input = flatten(editor).single { it["type"] == "input" }
        assertEquals(input.float("x"), empty.float("x"), 0.5f)
        assertTrue(empty.float("y") > 14f)
        // The editor says the same words as its hint. They are recorded once.
        assertEquals(1, Regex("\"Email\"").findAll(json).count())
        assertTrue(flatten(editor).none { it["type"] == "text" })

        // Over a field with a text the label is small, at the top.
        val filled = all.label("filled")
        assertEquals("Name", filled["text"])
        assertEquals(12f, filled.fontSize(), 0.5f)
        assertTrue(filled.float("y") < 12f)
        assertEquals("Ada", flatten(all.tagged("filled_editor")).single { it["type"] == "input" }["value"])
        // The label is drawn over the editor.
        val parts = children(all.tagged("filled")).map { it["id"] }
        assertTrue(parts.indexOf(filled["id"]) > parts.indexOf(all.holderOfEditor("filled")["id"]))
        assertTrue(filled.style()["color"] is String)

        // An outlined field has its label on its upper edge.
        val outlined = all.label("outlined")
        assertEquals("City", outlined["text"])
        assertEquals(12f, outlined.fontSize(), 0.5f)
        // A field with no label has none.
        assertTrue(children(all.tagged("plain")).none { it["type"] == "text" })

        // Typing into the empty field moves its label up, and the recording follows.
        val mark = events.size
        val field = made.getChildAt(0) as TextInputLayout
        onUi(made) { field.editText!!.setText("a@b.c") }
        Thread.sleep(500)
        assertReplayMatches("views-material-field-typed")
        val now = latestSnapshot().label("empty")
        assertEquals(empty["id"], now["id"])
        assertEquals(12f, now.fontSize(), 0.5f)
        assertTrue(now.float("y") < empty.float("y") - 6f)
        assertTrue(since(mark).any { it.type == 3 })
    }

    /** The child of the field named [name] that holds its editor. */
    private fun List<Map<*, *>>.holderOfEditor(name: String): Map<*, *> {
        val editor = tagged("${name}_editor")
        return children(tagged(name)).single { flatten(it).any { inside -> inside["id"] == editor["id"] } }
    }

    @Test
    fun theLabelIsMaskedLikeAnyOtherText() {
        showView { context ->
            column(
                context,
                field(context, "open", "Email"),
                field(context, "hidden", "Secret label").also { it.rrMask() },
                // The identifier's keywords are about what is typed, not about the label that names the field.
                field(context, "password", "Password"),
                field(context, "blocked", "Blocked label").also { it.rrBlock() },
            )
        }
        val all = recorded("views-material-field-masked")
        val json = events[1].toJson()
        assertEquals("Email", all.label("open")["text"])
        assertNull(all.label("open")["masked"])
        val hidden = all.label("hidden")
        assertEquals(true, hidden["masked"])
        assertFalse(json.contains("Secret label"))
        assertEquals("Password", all.label("password")["text"])
        assertFalse(json.contains("Blocked label"))
    }

    @Test
    fun theLineUnderAFilledTextField() {
        val made =
            showView { context ->
                column(
                    context,
                    field(context, "filled", "Name", "Ada"),
                    field(context, "outlined", "City", "Paris", com.google.android.material.R.attr.textInputOutlinedStyle),
                )
            }
        val all = recorded("views-material-line", RecordOptions { maskAllInputs = false })
        val field = all.tagged("filled")

        fun lines(wireframe: Map<*, *>): List<Map<*, *>> =
            children(wireframe).filter { it["type"] == "view" && it.style()["backgroundColor"] != null && it.float("height") <= 3f }
        // One thin line along the lower edge, as wide as the field.
        val line = lines(field).single()
        assertEquals(field.float("width"), line.float("width"), 0.5f)
        assertEquals(field.float("height"), line.float("y") + line.float("height"), 0.5f)
        assertEquals(1f, line.float("height"), 0.3f)
        // An outlined field has no such line.
        assertEquals(emptyList<Map<*, *>>(), lines(all.tagged("outlined")))

        // While the field is focused a second, thicker line of the theme's color lies over it.
        val layout = made.getChildAt(0) as TextInputLayout
        onUi(made) { layout.editText!!.requestFocus() }
        Thread.sleep(500)
        val focused = lines(again("views-material-line-focused").tagged("filled"))
        assertEquals(2, focused.size)
        assertEquals(line["id"], focused[0]["id"])
        assertEquals(2f, focused[1].float("height"), 0.3f)
        assertEquals(field.float("width"), focused[1].float("width"), 0.5f)
        assertTrue(focused[1].style()["backgroundColor"] != line.style()["backgroundColor"])
    }

    /** An app bar that collapses, with a picture area, a pinned toolbar and a title of the layout's own. */
    private fun appBar(
        context: Context,
        title: String,
        scrim: Int,
        toolbar: (Context) -> View,
    ): CoordinatorLayout {
        val screen = CoordinatorLayout(context)
        val bar = AppBarLayout(context).named("bar")
        val collapsing = CollapsingToolbarLayout(context).named("collapsing")
        collapsing.title = title
        collapsing.contentScrim = ColorDrawable(scrim)
        collapsing.scrimAnimationDuration = 50
        val picture = View(context).named("picture")
        picture.setBackgroundColor(Color.GREEN)
        collapsing
            .addView(
                picture,
                CollapsingToolbarLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT),
            )
        val pinned = toolbar(context)
        val params = CollapsingToolbarLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, px(56f))
        params.collapseMode = CollapsingToolbarLayout.LayoutParams.COLLAPSE_MODE_PIN
        collapsing.addView(pinned, params)
        val scroll = AppBarLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, px(200f))
        scroll.scrollFlags = AppBarLayout.LayoutParams.SCROLL_FLAG_SCROLL or AppBarLayout.LayoutParams.SCROLL_FLAG_EXIT_UNTIL_COLLAPSED
        bar.addView(collapsing, scroll)
        screen.addView(bar, CoordinatorLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        return screen
    }

    @Test
    fun theTitleAndTheScrimOfACollapsingToolbar() {
        val screen =
            showView { context ->
                appBar(context, "Wide open", Color.BLUE) {
                    Toolbar(it).named("toolbar").also { bar -> bar.addView(text(it, "action", "Edit")) }
                }
            }
        val bar = screen.getChildAt(0) as AppBarLayout
        val all = recorded("views-material-collapsing")
        val layout = all.tagged("collapsing")
        // The title is drawn large, at the lower edge, over everything inside the layout.
        val title = children(layout).last()
        assertEquals("text", title["type"])
        assertEquals("Wide open", title["text"])
        val large = title.fontSize()
        assertTrue(large >= 24f)
        assertTrue(title.float("y") > 120f)
        assertEquals(1, Regex("\"Wide open\"").findAll(events[1].toJson()).count())
        // While the bar is open no scrim is drawn: the picture shows.
        assertTrue(children(layout).none { it.style()["backgroundColor"] == "#0000ff" })
        assertEquals("#00ff00", all.tagged("picture").style()["backgroundColor"])

        // Collapsed, the title is as large as a toolbar's, in the toolbar, and the scrim covers the picture.
        onUi(screen) { bar.setExpanded(false, false) }
        Thread.sleep(700)
        assertReplayMatches("views-material-collapsed")
        val now = latestSnapshot()
        val collapsed = now.tagged("collapsing")
        val small = children(collapsed).last()
        assertEquals(title["id"], small["id"])
        assertEquals("Wide open", small["text"])
        assertTrue(small.fontSize() < large)
        // The layout has moved up, and the toolbar is pinned to what is left of it.
        assertTrue(small.float("y") in 144f..200f)
        // The scrim is drawn over the picture and under the toolbar.
        val scrim = children(collapsed).single { it.style()["backgroundColor"] == "#0000ff" }
        val order = children(collapsed).map { it["id"] }
        assertTrue(order.indexOf(scrim["id"]) > order.indexOf(now.tagged("picture")["id"]))
        val toolbar = children(collapsed).single { flatten(it).any { inside -> inside["identifier"] == "action" } }
        assertTrue(order.indexOf(scrim["id"]) < order.indexOf(toolbar["id"]))
        assertTrue(order.indexOf(small["id"]) > order.indexOf(toolbar["id"]))
        assertEquals(collapsed.float("width"), scrim.float("width"), 0.5f)
    }

    @Test
    fun aCollapsingToolbarWithAPlatformToolbarAndNoTitle() {
        val screen =
            showView { context ->
                appBar(context, "Hidden title", Color.BLUE) {
                    android.widget
                        .Toolbar(it)
                        .named("toolbar")
                        .also { bar -> bar.addView(text(it, "action", "Edit")) }
                }.also {
                    (it.getChildAt(0) as ViewGroup).getChildAt(0).let { layout ->
                        (layout as CollapsingToolbarLayout).isTitleEnabled = false
                    }
                }
            }
        val bar = screen.getChildAt(0) as AppBarLayout
        onUi(screen) { bar.setExpanded(false, false) }
        Thread.sleep(700)
        val all = recorded("views-material-collapsing-platform")
        val layout = all.tagged("collapsing")
        // A layout that draws no title records none.
        assertFalse(events[1].toJson().contains("Hidden title"))
        // The scrim is under Android's own toolbar too.
        val scrim = children(layout).single { it.style()["backgroundColor"] == "#0000ff" }
        val order = children(layout).map { it["id"] }
        val toolbar = children(layout).single { flatten(it).any { inside -> inside["identifier"] == "action" } }
        assertTrue(order.indexOf(scrim["id"]) < order.indexOf(toolbar["id"]))
        assertTrue(order.indexOf(scrim["id"]) > order.indexOf(all.tagged("picture")["id"]))
    }

    @Test
    fun theScrimIsRecordedWhenTheToolbarShowsNothing() {
        // A toolbar with nothing in it is not recorded. The scrim the layout draws under it still is.
        val screen = showView { context -> appBar(context, "Title", Color.BLUE) { Toolbar(it) } }
        val bar = screen.getChildAt(0) as AppBarLayout
        onUi(screen) { bar.setExpanded(false, false) }
        Thread.sleep(700)
        val all = recorded("views-material-collapsing-empty")
        val layout = all.tagged("collapsing")
        assertEquals(listOf("#00ff00", "#0000ff", null), children(layout).map { it.style()["backgroundColor"] })
        assertEquals("Title", children(layout).last()["text"])
    }

    @Test
    fun aTitleIsMaskedLikeAnyOtherText() {
        showView { context -> appBar(context, "Private title", Color.BLUE) { Toolbar(it).named("toolbar") }.also { it.rrMask() } }
        val all = recorded("views-material-collapsing-masked")
        val title = children(all.tagged("collapsing")).last()
        assertEquals("text", title["type"])
        assertEquals(true, title["masked"])
        assertFalse(events[1].toJson().contains("Private title"))
    }
}
