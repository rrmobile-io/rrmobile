package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import android.view.View
import android.widget.Button
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import androidx.fragment.app.commit
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav19PageBinding
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/*
 * The pages of the small app of NAV-19, and the nested flow some of them are in.
 */

/** The link the small app opens. */
internal const val DEEP_LINK = "rrmobile://demo/orders/7"

/** The first page of the Home tab, which is under every other page. */
internal const val PAGE_HOME = "home/start"

/** The first step of the nested flow. */
private const val PAGE_FLOW = "home/checkout/address"

/** A move a page offers. */
internal enum class Move { Push, Replace, Nested, DeepLink, Leave, Pop }

/** One move of one page: the label of its button, and for a push or a replace the page it opens. */
internal class PageAction(val move: Move, val label: String, val target: String? = null)

/** One page: its name, what it was opened with, a color, and the moves it offers. */
internal class Page(val name: String, val detail: String, val tone: Int, val actions: List<PageAction>)

/** Who a page asks to move, and tells that it is on the screen: the small app, or the nested flow a page is in. */
internal interface NavPageHost {
    fun move(action: PageAction, from: NavPageFragment)
    fun shown(route: String, under: String?)
}

private val Pop = PageAction(Move.Pop, "Pop: go back")
private val Link = PageAction(Move.DeepLink, "Deep link: $DEEP_LINK")

/** The page a route names. A route is a path, as in the Compose catalog: "home/item/2" is item 2 of the Home tab. */
internal fun pageOf(route: String): Page {
    val number = route.substringAfterLast('/').toIntOrNull() ?: 1
    return when {
        route == PAGE_HOME -> Page(
            name = "Home",
            detail = "Route home/start, the first page of the tab \"home\".",
            tone = 0,
            actions = listOf(
                PageAction(Move.Push, "Push: open item 1", "home/item/1"),
                PageAction(Move.Nested, "Nested flow: start the checkout"),
                Link,
            ),
        )
        route.startsWith("home/item/") -> Page(
            name = "Item $number",
            detail = "Route home/item/{number}, with number = $number.",
            tone = number,
            actions = listOf(
                PageAction(Move.Push, "Push: open item ${number + 1}", "home/item/${number + 1}"),
                PageAction(Move.Replace, "Replace: item ${number + 1} takes this page's place", "home/item/${number + 1}"),
                Pop,
            ),
        )
        route == PAGE_FLOW -> Page(
            name = "Checkout, step 1 of 3",
            detail = "Route home/checkout/address, the first page of the nested flow \"home/checkout\": " +
                "a fragment with child fragments and a back stack of its own.",
            tone = 1,
            actions = listOf(PageAction(Move.Push, "Push: next step", "home/checkout/payment"), Pop),
        )
        route == "home/checkout/payment" -> Page(
            name = "Checkout, step 2 of 3",
            detail = "Route home/checkout/payment.",
            tone = 2,
            actions = listOf(PageAction(Move.Push, "Push: next step", "home/checkout/done"), Pop),
        )
        route == "home/checkout/done" -> Page(
            name = "Checkout, step 3 of 3",
            detail = "Route home/checkout/done. Leaving pops the whole flow, all three steps at once.",
            tone = 0,
            actions = listOf(PageAction(Move.Leave, "Leave the nested flow"), Pop),
        )
        route == "search/start" -> Page(
            name = "Search",
            detail = "Route search/start, the first page of the tab \"search\".",
            tone = 0,
            actions = listOf(PageAction(Move.Push, "Push: open result 1", "search/result/1"), Link),
        )
        route.startsWith("search/result/") -> Page(
            name = "Result $number",
            detail = "Route search/result/{number}, with number = $number.",
            tone = number,
            actions = listOf(PageAction(Move.Push, "Push: open result ${number + 1}", "search/result/${number + 1}"), Pop),
        )
        route == "profile/start" -> Page(
            name = "Profile",
            detail = "Route profile/start, the first page of the tab \"profile\".",
            tone = 0,
            actions = listOf(PageAction(Move.Push, "Push: open order 1", "profile/orders/1"), Link),
        )
        else -> Page(
            name = "Order $number",
            detail = "Route profile/orders/{number}, with number = $number. " +
                "A link that fits rrmobile://demo/orders/{number} opens this page.",
            tone = number,
            actions = listOf(PageAction(Move.Push, "Push: open order ${number + 1}", "profile/orders/${number + 1}"), Pop),
        )
    }
}

/** One page of the small app. Its arguments are its route and what the strip says is under it. */
internal class NavPageFragment : Fragment(R.layout.views_cat_nav_19_page) {

    val route: String get() = requireArguments().getString(ARG_ROUTE, PAGE_HOME)
    val under: String? get() = requireArguments().getString(ARG_UNDER)

    /** The nearest host: the nested flow for its steps, the small app for every other page. */
    private val host: NavPageHost
        get() = generateSequence(parentFragment) { it.parentFragment }.filterIsInstance<NavPageHost>().first()

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatNav19PageBinding.bind(view)
        val page = pageOf(route)
        val color = when (page.tone % 3) {
            0 -> MaterialR.attr.colorSurface
            1 -> MaterialR.attr.colorSurfaceContainerHigh
            else -> MaterialR.attr.colorSecondaryContainer
        }
        view.setBackgroundColor(view.context.themeColor(color))
        binding.nav19PageName.text = page.name
        binding.nav19PageDetail.text = page.detail
        page.actions.forEach { action ->
            val button: Button = when (action.move) {
                Move.Push -> binding.nav19Push
                Move.Replace -> binding.nav19Replace
                Move.Nested -> binding.nav19Nested
                Move.DeepLink -> binding.nav19DeepLink
                Move.Leave -> binding.nav19Leave
                Move.Pop -> binding.nav19Pop
            }
            button.text = action.label
            button.isVisible = true
            button.setOnClickListener { host.move(action, this) }
        }
    }

    override fun onResume() {
        super.onResume()
        host.shown(route, under)
    }

    companion object {
        private const val ARG_ROUTE = "route"
        private const val ARG_UNDER = "under"

        fun create(route: String, under: String?): NavPageFragment =
            NavPageFragment().apply {
                arguments = Bundle().apply {
                    putString(ARG_ROUTE, route)
                    putString(ARG_UNDER, under)
                }
            }
    }
}

/**
 * The nested flow of the small app: the three steps of a checkout as child fragments of this
 * one, on a back stack of its own. To the small app the whole flow is one page, so leaving it
 * takes all its steps at once.
 */
internal class NavFlowFragment : Fragment(R.layout.views_cat_nav_19_flow), NavPageHost {

    private val outer: NavPageHost
        get() = generateSequence(parentFragment) { it.parentFragment }.filterIsInstance<NavPageHost>().first()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) {
            childFragmentManager.commit {
                setReorderingAllowed(true)
                replace(R.id.nav_19_flow_host, NavPageFragment.create(PAGE_FLOW, requireArguments().getString(ARG_UNDER)))
            }
        }
    }

    override fun move(action: PageAction, from: NavPageFragment) {
        if (action.move == Move.Push) {
            childFragmentManager.commit {
                setReorderingAllowed(true)
                replace(R.id.nav_19_flow_host, NavPageFragment.create(checkNotNull(action.target), under = from.route))
                addToBackStack(null)
            }
        } else {
            // Going back and leaving are the small app's business: this flow is one of its pages.
            outer.move(action, from)
        }
    }

    override fun shown(route: String, under: String?) = outer.shown(route, under)

    companion object {
        private const val ARG_UNDER = "under"

        fun create(under: String?): NavFlowFragment =
            NavFlowFragment().apply { arguments = Bundle().apply { putString(ARG_UNDER, under) } }
    }
}
