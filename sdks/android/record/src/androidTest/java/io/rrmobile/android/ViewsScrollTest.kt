package io.rrmobile.android

import android.content.Context
import android.graphics.Color
import android.view.SurfaceView
import android.view.TextureView
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import android.widget.ArrayAdapter
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.widget.NestedScrollView
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.viewpager.widget.PagerAdapter
import androidx.viewpager.widget.PagerTitleStrip
import androidx.viewpager.widget.ViewPager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** A view named as a map view is: by the last part of its class name (feature spec 007, rule 33). */
class MapView(
    context: Context,
) : FrameLayout(context)

/** Scrolling, lists and content with no structure (feature spec 007, rules 31 to 33). */
@RunWith(AndroidJUnit4::class)
class ViewsScrollTest : ViewsRecorderTest() {
    private fun rows(
        context: Context,
        count: Int,
        across: Boolean = false,
    ): LinearLayout {
        val list = LinearLayout(context)
        list.orientation = if (across) LinearLayout.HORIZONTAL else LinearLayout.VERTICAL
        repeat(count) { index ->
            list.addView(TextView(context).apply { text = "row $index" }, LinearLayout.LayoutParams(px(if (across) 60f else 100f), px(40f)))
        }
        return list
    }

    private class Rows : RecyclerView.Adapter<RecyclerView.ViewHolder>() {
        override fun getItemCount(): Int = 100

        override fun onCreateViewHolder(
            parent: ViewGroup,
            viewType: Int,
        ): RecyclerView.ViewHolder {
            val row = TextView(parent.context)
            row.layoutParams =
                RecyclerView.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, (40 * parent.resources.displayMetrics.density).toInt())
            return object : RecyclerView.ViewHolder(row) {}
        }

        override fun onBindViewHolder(
            holder: RecyclerView.ViewHolder,
            position: Int,
        ) {
            (holder.itemView as TextView).text = "item $position"
        }
    }

    @Test
    fun scrollingViews() {
        var down: ScrollView? = null
        var across: HorizontalScrollView? = null
        var nested: NestedScrollView? = null
        var moved: FrameLayout? = null
        var padded: ScrollView? = null
        val screen =
            showView { context ->
                fun size(
                    view: View,
                    height: Float = 100f,
                ): View = view.also { it.layoutParams = LinearLayout.LayoutParams(px(120f), px(height)) }
                column(
                    context,
                    size(
                        ScrollView(context).named("down").also {
                            it.addView(rows(context, 20))
                            down = it
                        },
                    ),
                    size(
                        HorizontalScrollView(context).named("across").also {
                            it.addView(rows(context, 10, across = true))
                            across = it
                        },
                        40f,
                    ),
                    size(
                        NestedScrollView(context).named("nested").also {
                            it.addView(rows(context, 20))
                            nested = it
                        },
                    ),
                    // Any view that moves its content by its scroll position.
                    size(
                        FrameLayout(context).named("moved").also {
                            it.addView(text(context, "inside_moved", "Moved"))
                            moved = it
                        },
                        40f,
                    ),
                    // A scrolling view that clips to its padding scrolls inside the box of the padding.
                    size(
                        ScrollView(context).named("padded").also {
                            it.setPadding(0, px(10f), 0, px(10f))
                            it.addView(rows(context, 20))
                            padded = it
                        },
                    ),
                    size(FrameLayout(context).named("still").also { it.addView(text(context, "inside_still", "Still")) }, 20f),
                )
            }
        val all = recorded("views-scrolling")
        // A scrolling view says how far its content has moved, also at the start, and its children sit in the content.
        val downBox = all.tagged("down")
        assertEquals("view", downBox["type"])
        assertEquals(0f, downBox["scrollY"])
        assertNull(downBox["scrollX"])
        val content = children(downBox).single()
        assertEquals(800f, content.float("height"), 1f)
        assertEquals(20, children(content).size)
        assertEquals(0f, all.tagged("across")["scrollX"])
        assertNull(all.tagged("across")["scrollY"])
        assertEquals(0f, all.tagged("nested")["scrollY"])
        // A view that has not scrolled is no scrolling wireframe.
        assertNull(all.tagged("moved")["scrollY"])
        assertNull(all.tagged("still")["scrollY"])
        // The box of the padding scrolls and cuts the content off.
        val paddedBox = all.tagged("padded")
        assertNull(paddedBox["scrollY"])
        val inner = children(paddedBox).single()
        assertEquals(0f, inner["scrollY"])
        assertEquals(10f, inner.float("y"), 0.3f)
        assertEquals(80f, inner.float("height"), 0.5f)
        assertEquals(0f, children(inner).single().float("y"), 0.3f)

        // Scrolling is a scroll event, and no change to the UI.
        val mark = events.size
        onUi(screen) {
            down!!.scrollTo(0, px(60f))
            across!!.scrollTo(px(30f), 0)
            nested!!.scrollTo(0, px(20f))
            moved!!.scrollTo(0, px(5f))
            padded!!.scrollTo(0, px(40f))
        }
        settle()
        val scrolls = since(mark).incremental(3)

        fun last(id: Any?) = scrolls.last { it["id"] == id }
        assertEquals(60f, (last(downBox["id"])["y"] as Number).toFloat(), 0.5f)
        assertEquals(30f, (last(all.tagged("across")["id"])["x"] as Number).toFloat(), 0.5f)
        assertEquals(20f, (last(all.tagged("nested")["id"])["y"] as Number).toFloat(), 0.5f)
        assertEquals(40f, (last(inner["id"])["y"] as Number).toFloat(), 0.5f)
        val changes = since(mark).incremental(0)
        assertTrue(changes.flatMap { it.list("adds") + it.list("removes") + it.list("texts") }.isEmpty())
        // The view that scrolled for the first time became a scrolling wireframe: a change of its own.
        val movedId = all.tagged("moved")["id"]
        assertEquals(listOf(movedId), changes.flatMap { it.list("attributes") }.map { it["id"] })

        // Once it has scrolled it stays one, so that going back to the start is a scroll too.
        val again = events.size
        onUi(screen) { moved!!.scrollTo(0, 0) }
        settle()
        assertEquals(0f, (since(again).incremental(3).single { it["id"] == movedId }["y"] as Number).toFloat(), 0.01f)
        assertEquals(emptyList<Any>(), since(again).incremental(0))
        assertReplayMatches("views-scrolling")
    }

    @Test
    fun theReplayScrollsAsFarAsTheDevice() {
        var open: NestedScrollView? = null
        var plain: ScrollView? = null
        val screen =
            showView { context ->
                fun size(
                    view: View,
                    height: Float = 100f,
                ): View = view.also { it.layoutParams = LinearLayout.LayoutParams(px(120f), px(height)) }
                column(
                    context,
                    // Content that shows in the padding: the padding at the end lies past the child.
                    size(
                        NestedScrollView(context).named("open").also {
                            it.clipToPadding = false
                            it.setPadding(0, px(8f), 0, px(40f))
                            it.addView(rows(context, 20))
                            open = it
                        },
                    ),
                    size(
                        ScrollView(context).named("plain_open").also {
                            it.clipToPadding = false
                            it.setPadding(0, 0, 0, px(40f))
                            it.addView(rows(context, 20))
                            plain = it
                        },
                    ),
                    size(
                        HorizontalScrollView(context).named("across_open").also {
                            it.clipToPadding = false
                            it.setPadding(0, 0, px(30f), 0)
                            it.addView(rows(context, 10, across = true))
                        },
                        40f,
                    ),
                    // AndroidX's scroll view scrolls on past its child's margins too.
                    size(
                        NestedScrollView(context).named("margins").also {
                            val params = FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
                            params.topMargin = px(8f)
                            params.bottomMargin = px(24f)
                            it.addView(rows(context, 20), params)
                        },
                    ),
                    // Content cut off at the padding scrolls inside the box of the padding, as far as the child reaches.
                    size(
                        ScrollView(context).named("boxed").also {
                            it.setPadding(0, px(10f), 0, px(10f))
                            it.addView(rows(context, 20))
                        },
                    ),
                    size(ScrollView(context).named("plain").also { it.addView(rows(context, 20)) }),
                )
            }
        val all = recorded("views-scroll-end")

        // An empty view takes the content from the end of the child to where the device stops scrolling.
        fun end(name: String): Map<*, *> {
            val box = all.tagged(name)
            val parts = children(box)
            assertEquals(name, 2, parts.size)
            val spacer = parts.last()
            assertEquals("view", spacer["type"])
            assertNull(spacer["style"])
            assertNull(spacer["children"])
            return spacer
        }
        val openEnd = end("open")
        assertEquals(808f, openEnd.float("y"), 0.5f)
        assertEquals(40f, openEnd.float("height"), 0.5f)
        val plainEnd = end("plain_open")
        assertEquals(800f, plainEnd.float("y"), 0.5f)
        assertEquals(40f, plainEnd.float("height"), 0.5f)
        val acrossEnd = end("across_open")
        assertEquals(children(all.tagged("across_open"))[0].float("width"), acrossEnd.float("x"), 0.2f)
        assertEquals(30f, acrossEnd.float("width"), 0.5f)
        val marginsEnd = end("margins")
        assertEquals(808f, marginsEnd.float("y"), 0.5f)
        assertEquals(24f, marginsEnd.float("height"), 0.5f)
        // Where the child reaches as far as the device scrolls, nothing is added.
        assertEquals(1, children(children(all.tagged("boxed")).single()).size)
        assertEquals(1, children(all.tagged("plain")).size)

        // Scrolled to the end, the device shows the end of the content at the bottom of the view.
        val mark = events.size
        onUi(screen) {
            open!!.scrollTo(0, px(10_000f))
            plain!!.scrollTo(0, px(10_000f))
        }
        settle()
        val scrolls = since(mark).incremental(3)

        fun last(name: String) = (scrolls.last { it["id"] == all.tagged(name)["id"] }["y"] as Number).toFloat()
        assertEquals(openEnd.float("y") + openEnd.float("height") - 100f, last("open"), 0.5f)
        assertEquals(plainEnd.float("y") + plainEnd.float("height") - 100f, last("plain_open"), 0.5f)
        assertReplayMatches("views-scroll-end")
    }

    /** Three pages of views, each a text, with their titles. */
    private class Pages : PagerAdapter() {
        override fun getCount(): Int = 3

        override fun getPageTitle(position: Int): CharSequence = "Title ${position + 1}"

        override fun isViewFromObject(
            view: View,
            page: Any,
        ): Boolean = view === page

        override fun instantiateItem(
            container: ViewGroup,
            position: Int,
        ): Any {
            val page = TextView(container.context)
            page.text = "Page ${position + 1}"
            page.gravity = android.view.Gravity.CENTER
            container.addView(page)
            return page
        }

        override fun destroyItem(
            container: ViewGroup,
            position: Int,
            page: Any,
        ) = container.removeView(page as View)
    }

    @Test
    fun theFirstPagerHoldsItsPagesAndTitles() {
        var view: ViewPager? = null
        showView { context ->
            column(
                context,
                ViewPager(context).named("pager").also {
                    view = it
                    it.layoutParams = ViewGroup.LayoutParams(px(300f), px(120f))
                    val strip = PagerTitleStrip(context)
                    it
                        .addView(
                            strip,
                            ViewPager.LayoutParams().also { params ->
                                params.height = ViewGroup.LayoutParams.WRAP_CONTENT
                                params.gravity = android.view.Gravity.TOP
                            },
                        )
                    it.adapter = Pages()
                },
            )
        }
        // Its drawing order answers only with a page transformer: the pager is read in the order it holds its views.
        val all = recorded("views-view-pager")
        val pager = all.tagged("pager")
        val texts = flatten(pager).texts()
        assertEquals(listOf("Title 1", "Title 2", "Page 1", "Page 2"), texts)
        // The next page is a scroll of the pager, and the strip of titles moves with it to stay in place.
        onUi(view!!) { view!!.setCurrentItem(1, false) }
        val after = again("views-view-pager-next")
        val turned = after.tagged("pager")
        assertEquals(300f, turned.float("scrollX"), 0.5f)
        val strip = children(turned).first()
        assertEquals(turned.float("scrollX"), strip.float("x"), 0.5f)
        assertTrue(flatten(turned).texts().containsAll(listOf("Title 2", "Page 2", "Page 3")))
        assertReplayMatches("views-view-pager")
    }

    @Test
    fun listsMakeTheirItemsAsTheyCome() {
        var recycler: RecyclerView? = null
        val screen =
            showView { context ->
                column(
                    context,
                    RecyclerView(context).named("recycler").also {
                        it.layoutManager = LinearLayoutManager(context)
                        it.adapter = Rows()
                        it.itemAnimator = null
                        it.layoutParams = LinearLayout.LayoutParams(px(160f), px(120f))
                        recycler = it
                    },
                    ListView(context).named("list").also {
                        it.adapter =
                            ArrayAdapter(context, android.R.layout.simple_list_item_1, (0 until 50).map { index -> "entry $index" })
                        it.layoutParams = LinearLayout.LayoutParams(px(160f), px(100f))
                    },
                    // A list with padding that its items scroll under holds them in the box of the padding.
                    RecyclerView(context).named("padded_list").also {
                        it.layoutManager = LinearLayoutManager(context)
                        it.adapter = Rows()
                        it.setPadding(0, px(8f), 0, px(8f))
                        it.layoutParams = LinearLayout.LayoutParams(px(160f), px(96f))
                    },
                )
            }
        val all = recorded("views-lists")
        // An ordinary view that cuts its items off, with no scroll position.
        val list = all.tagged("recycler")
        assertEquals("view", list["type"])
        assertEquals(true, list.style()["clip"])
        assertNull(list["scrollY"])
        assertEquals(listOf("item 0", "item 1", "item 2"), children(list).map { it["text"] })
        val first = children(list)[0]["id"]

        val entries = all.tagged("list")
        assertEquals(true, entries.style()["clip"])
        assertEquals("entry 0", flatten(entries).first { it["type"] == "text" }["text"])
        assertFalse(events[1].toJson().contains("entry 20"))

        val padded = all.tagged("padded_list")
        assertEquals(true, padded.style()["clip"])
        val inner = children(padded).single()
        assertEquals(true, inner.style()["clip"])
        assertEquals(8f, inner.float("y"), 0.3f)
        assertEquals(0f, children(inner)[0].float("y"), 0.3f)

        // Scrolling it is a change to the UI: items come, move and go.
        val mark = events.size
        onUi(screen) { recycler!!.scrollBy(0, px(60f)) }
        settle()
        assertEquals(emptyList<Any>(), since(mark).incremental(3).filter { it["id"] == list["id"] })
        val changes = since(mark).incremental(0)
        assertTrue(changes.isNotEmpty())
        val now = again("views-lists-scrolled")
        val items = children(now.tagged("recycler"))
        assertEquals(listOf("item 1", "item 2", "item 3", "item 4"), items.map { it["text"] })
        assertEquals(-20f, items[0].float("y"), 0.5f)
        // The row that left was not on the screen any more, and no ID is used twice.
        assertFalse(items.any { it["id"] == first && it["text"] == "item 0" })
        assertEquals(now.size, now.map { it["id"] }.toSet().size)
        assertReplayMatches("views-lists")
    }

    @Test
    fun contentWithNoStructure() {
        showView { context ->
            fun size(view: View): View = view.also { it.layoutParams = LinearLayout.LayoutParams(px(80f), px(40f)) }
            column(
                context,
                size(SurfaceView(context).named("surface")),
                size(TextureView(context).named("texture")),
                size(WebView(context).named("web")),
                size(
                    MapView(context).named("map").also {
                        it.setBackgroundColor(Color.GREEN)
                        it.addView(text(context, "in_map", "Inside the map"))
                    },
                ),
            )
        }
        val all = recorded("views-unstructured")

        fun placeholder(name: String): Any? =
            all.tagged(name).also {
                assertEquals("placeholder", it["type"])
                assertNull(it["children"])
                assertEquals(80f, it.float("width"), 0.3f)
            }["label"]
        assertEquals("video", placeholder("surface"))
        assertEquals("video", placeholder("texture"))
        assertEquals("web", placeholder("web"))
        assertEquals("map", placeholder("map"))
        // Nothing inside them is recorded.
        assertNull(all.tagged("map")["style"])
        assertFalse(events[1].toJson().contains("Inside the map"))
    }
}
