package io.rrmobile.demo.views.catalog.input

import android.os.Bundle
import android.view.ContextThemeWrapper
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.activity.OnBackPressedCallback
import androidx.appcompat.widget.Toolbar
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnAttach
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.core.view.updatePadding
import androidx.core.widget.doAfterTextChanged
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.appbar.AppBarLayout
import com.google.android.material.search.SearchBar
import com.google.android.material.search.SearchView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatInp13SuggestionBinding
import io.rrmobile.demo.databinding.ViewsCatInpSearchAppBarBinding
import io.rrmobile.demo.databinding.ViewsCatInpSearchScreenBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.catalog.CatalogNavigator
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity

/** Which search bar of INP-12 the search screen shows. */
enum class SearchBarKind {
    /** The standard bar: `Widget.Material3.SearchBar`. */
    Standard,

    /** The standard bar that starts with a text. */
    WithText,

    /** `Widget.Material3.SearchBar.Outlined`. */
    Outlined,

    /** The expressive bar in an app bar, whose SearchView grows out of the bar. */
    AppBar,

    /** The expressive bar with its text in the middle. */
    Centered,
}

/**
 * The search screen of INP-13: a Material SearchBar at the top and the SearchView it expands
 * into, with a list of suggestions that follows what is typed. The SearchView is a view of this
 * screen, drawn over it; it is not a window of its own.
 *
 * A search, made with the search key or by picking a suggestion, closes the SearchView, shows in
 * the bar, and goes back to the section as a fragment result under [RESULT].
 *
 * The screen has a top bar of its own, so it keeps itself clear of the system bars and the
 * keyboard.
 */
class SearchScreenFragment : Fragment() {

    /** The views of the screen. Its two layouts have them under the same IDs. */
    private class Views(
        val appBar: AppBarLayout,
        /** The toolbar that has the back arrow and the settings action: the search bar, or the one around it. */
        val toolbar: Toolbar,
        val searchBar: SearchBar,
        val searchView: SearchView,
        val content: View,
        val suggestions: RecyclerView,
        val empty: TextView,
        val lastSearch: TextView,
    )

    private val kind: SearchBarKind get() = SearchBarKind.valueOf(requireArguments().getString(ARG_KIND)!!)

    /** The suggestions are in A to Z order, not in the order of the list. */
    private var sorted = false

    /** The search opened by itself once, because the screen was opened from a bar. */
    private var expandedOnce = false

    private val suggestions = SuggestionsAdapter(::search)

    private var views: Views? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        sorted = savedInstanceState?.getBoolean(KEY_SORTED) ?: false
        expandedOnce = savedInstanceState?.getBoolean(KEY_EXPANDED_ONCE) ?: false
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(KEY_SORTED, sorted)
        outState.putBoolean(KEY_EXPANDED_ONCE, expandedOnce)
    }

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
        // The standard layout takes the style of its bar from the theme.
        val barStyle = when (kind) {
            SearchBarKind.Outlined -> R.style.ThemeOverlay_Rrmobile_Inp_SearchBar_Outlined
            SearchBarKind.Centered -> R.style.ThemeOverlay_Rrmobile_Inp_SearchBar_Centered
            else -> R.style.ThemeOverlay_Rrmobile_Inp_SearchBar
        }
        val layout = if (kind == SearchBarKind.AppBar) R.layout.views_cat_inp_search_app_bar else R.layout.views_cat_inp_search_screen
        return inflater.cloneInContext(ContextThemeWrapper(requireContext(), barStyle)).inflate(layout, container, false)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val views = if (kind == SearchBarKind.AppBar) {
            with(ViewsCatInpSearchAppBarBinding.bind(view)) {
                Views(inp13AppBarLayout, inp13Toolbar, inp13SearchBar, inp13SearchView, inp13Content, inp13Suggestions, inp13Empty, inp13LastSearch)
            }
        } else {
            with(ViewsCatInpSearchScreenBinding.bind(view)) {
                Views(inp13AppBarLayout, inp13SearchBar, inp13SearchBar, inp13SearchView, inp13Content, inp13Suggestions, inp13Empty, inp13LastSearch)
            }
        }
        keepClearOfInsets(view, views)

        views.toolbar.setNavigationOnClickListener { (requireActivity() as CatalogNavigator).back() }
        views.toolbar.setOnMenuItemClickListener { item ->
            if (item.itemId == R.id.inp_13_settings) (requireActivity() as ViewsBaseActivity).openSettings()
            true
        }
        // A screen that is made again gets the bar's text back from the bar itself.
        if (savedInstanceState == null) views.searchBar.setText(requireArguments().getString(ARG_QUERY))

        views.suggestions.layoutManager = LinearLayoutManager(requireContext())
        views.suggestions.adapter = suggestions
        // app:layout_anchor in the layout ties the SearchView to its bar: a tap on the bar opens
        // it with the bar's text. What it does with the text is set up here.
        val searchView = views.searchView
        searchView.inflateMenu(R.menu.views_cat_inp_search_view)
        searchView.setOnMenuItemClickListener { item ->
            sorted = !sorted
            item.title = sortTitle()
            showSuggestions(views)
            true
        }
        searchView.toolbar.menu.findItem(R.id.inp_13_sort).title = sortTitle()
        searchView.editText.doAfterTextChanged { showSuggestions(views) }
        searchView.editText.setOnEditorActionListener { _, _, _ ->
            search(searchView.text.toString().trim())
            true
        }
        showSuggestions(views)

        // Back closes the search before it leaves the screen. On new versions of Android the
        // SearchView does this itself and this callback is not reached.
        val closeSearch = object : OnBackPressedCallback(searchView.isShowing) {
            override fun handleOnBackPressed() = searchView.hide()
        }
        searchView.addTransitionListener { _, _, state ->
            closeSearch.isEnabled = state == SearchView.TransitionState.SHOWING || state == SearchView.TransitionState.SHOWN
        }
        requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, closeSearch)

        // Opened from a bar of INP-12: the tap on that bar opens the search.
        if (requireArguments().getBoolean(ARG_EXPAND) && !expandedOnce) {
            expandedOnce = true
            views.searchBar.doOnLayout { bar -> bar.post { if (isAdded && !searchView.isShowing) searchView.show() } }
        }
        this.views = views
    }

    override fun onDestroyView() {
        super.onDestroyView()
        views = null
    }

    override fun onResume() {
        super.onResume()
        Recording.screen("views/catalog/input/search", ViewsCatalogActivity.OWNER)
    }

    private fun sortTitle(): String = if (sorted) "Sort as listed" else "Sort from A to Z"

    /** Shows the suggestions that hold what is typed in the SearchView. */
    private fun showSuggestions(views: Views) {
        val query = views.searchView.text.toString().trim()
        val all = resources.getStringArray(R.array.views_cat_inp_searches)
        val matches = all.filter { it.contains(query, ignoreCase = true) }
        suggestions.submitList(if (sorted) matches.sorted() else matches)
        views.empty.isVisible = matches.isEmpty()
        views.empty.text = "No suggestions for “$query”"
    }

    /** A search was made: the bar shows it, the SearchView closes, and the section hears of it. */
    private fun search(query: String) {
        val views = views ?: return
        views.searchBar.setText(query)
        views.searchView.hide()
        views.lastSearch.text = "Last search: “$query”"
        val result = Bundle().apply {
            // Only a screen that was opened from a bar has a bar to tell.
            if (requireArguments().getBoolean(ARG_EXPAND)) putString(RESULT_KIND, kind.name)
            putString(RESULT_QUERY, query)
        }
        parentFragmentManager.setFragmentResult(RESULT, result)
    }

    /**
     * The app bar stays under the status bar, and the page and the suggestions end above the
     * navigation bar and the keyboard. The SearchView keeps its own field under the status bar.
     */
    private fun keepClearOfInsets(root: View, views: Views) {
        val appBarTop = views.appBar.paddingTop
        val contentBottom = views.content.paddingBottom
        ViewCompat.setOnApplyWindowInsetsListener(root) { _, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            val bottom = maxOf(bars.bottom, insets.getInsets(WindowInsetsCompat.Type.ime()).bottom)
            root.updatePadding(left = bars.left, right = bars.right)
            views.appBar.updatePadding(top = appBarTop + bars.top)
            views.content.updatePadding(bottom = contentBottom + bottom)
            views.suggestions.updatePadding(bottom = bottom)
            insets
        }
        // The screen is added after the window got its insets, so it asks for them again.
        root.doOnAttach(ViewCompat::requestApplyInsets)
    }

    /** The list of suggestions in the SearchView. A tap on one makes that search. */
    private class SuggestionsAdapter(
        private val onPick: (String) -> Unit,
    ) : ListAdapter<String, SuggestionsAdapter.Holder>(SameText) {

        class Holder(val binding: ViewsCatInp13SuggestionBinding) : RecyclerView.ViewHolder(binding.root)

        override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
            Holder(ViewsCatInp13SuggestionBinding.inflate(LayoutInflater.from(parent.context), parent, false))

        override fun onBindViewHolder(holder: Holder, position: Int) {
            val suggestion = getItem(position)
            holder.binding.inp13SuggestionText.text = suggestion
            holder.binding.root.setOnClickListener { onPick(suggestion) }
        }

        private object SameText : DiffUtil.ItemCallback<String>() {
            override fun areItemsTheSame(oldItem: String, newItem: String) = oldItem == newItem

            override fun areContentsTheSame(oldItem: String, newItem: String) = oldItem == newItem
        }
    }

    companion object {
        /** The fragment result of a search: [RESULT_KIND] and [RESULT_QUERY]. */
        const val RESULT = "inp-13-search"

        /** The name of the [SearchBarKind] of the bar of INP-12 the screen was opened from, if it was. */
        const val RESULT_KIND = "kind"

        /** What was searched for. */
        const val RESULT_QUERY = "query"

        private const val ARG_KIND = "kind"
        private const val ARG_QUERY = "query"
        private const val ARG_EXPAND = "expand"
        private const val KEY_SORTED = "sorted"
        private const val KEY_EXPANDED_ONCE = "expandedOnce"

        /**
         * @param query the text the bar starts with
         * @param expand true to open the search right away, as a tap on a bar of INP-12 does
         */
        fun newInstance(kind: SearchBarKind, query: String = "", expand: Boolean = false) = SearchScreenFragment().apply {
            arguments = Bundle().apply {
                putString(ARG_KIND, kind.name)
                putString(ARG_QUERY, query)
                putBoolean(ARG_EXPAND, expand)
            }
        }
    }
}
