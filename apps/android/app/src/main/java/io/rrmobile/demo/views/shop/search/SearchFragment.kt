package io.rrmobile.demo.views.shop.search

import android.os.Bundle
import android.view.View
import androidx.activity.OnBackPressedCallback
import androidx.annotation.OptIn
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnLayout
import androidx.core.view.updatePadding
import androidx.core.widget.doAfterTextChanged
import androidx.fragment.app.activityViewModels
import com.google.android.material.badge.BadgeDrawable
import com.google.android.material.badge.BadgeUtils
import com.google.android.material.badge.ExperimentalBadgeUtils
import com.google.android.material.search.SearchView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopSearchBinding
import io.rrmobile.demo.shop.ShopTab
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.shop.ShopArgs
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.shop.ShopScreen
import io.rrmobile.demo.views.shop.components.ShopTabs
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * SHP-06: search with filters. A top bar with a search bar (INP-12) that opens to a full-screen
 * search view (INP-13), with recent searches and suggestions. A filter sheet (OVL-06) holds a
 * price range slider (SEL-05), size chips (SEL-08), colour swatches and switches (SEL-03).
 * "Search by photo" opens the camera (PLC-06). The search text is typed input.
 */
class SearchFragment : ShopFragment(R.layout.views_shop_search) {

    override val screenName: String get() = "search"

    private val history: SearchHistory by activityViewModels()

    private var binding: ViewsShopSearchBinding? = null
    private var results: SearchResultsAdapter? = null
    private var suggestions: SearchSuggestionsAdapter? = null
    private var filterBadge: BadgeDrawable? = null

    /** Makes the system's back close the open search view before it leaves the screen. */
    private var closeSearch: OnBackPressedCallback? = null

    /** The search the results are for. */
    private var query = ""

    /** What the search field holds. It differs from [query] while a new search is being typed. */
    private var typed = ""
    private var filters = SearchFilters()

    /** True once the search view was opened for [ShopArgs.EXPAND], so it opens only the first time. */
    private var startHandled = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) {
            query = savedInstanceState.getString(STATE_QUERY).orEmpty()
            typed = savedInstanceState.getString(STATE_TYPED).orEmpty()
            filters = SearchFilters.fromBundle(savedInstanceState.getBundle(STATE_FILTERS))
            startHandled = savedInstanceState.getBoolean(STATE_START_HANDLED)
        }
        childFragmentManager.setFragmentResultListener(SearchFilterSheet.RESULT, this) { _, result ->
            filters = SearchFilters.fromBundle(result)
            showResults()
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(STATE_QUERY, query)
        outState.putString(STATE_TYPED, typed)
        outState.putBundle(STATE_FILTERS, filters.toBundle())
        outState.putBoolean(STATE_START_HANDLED, startHandled)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopSearchBinding.bind(view)
        this.binding = binding
        applyWindowInsets(binding.root, top = binding.shp06AppBar, bottom = null)
        ShopTabs.bind(binding.shpTabs.root, ShopTab.Search, this)

        binding.shp06Back.setOnClickListener { navigator.back() }
        binding.shp06Filters.setOnClickListener {
            if (childFragmentManager.findFragmentByTag(FILTERS_TAG) == null) {
                SearchFilterSheet.newInstance(query, filters).show(childFragmentManager, FILTERS_TAG)
            }
        }
        binding.shp06Settings.setOnClickListener { (requireActivity() as ViewsBaseActivity).openSettings() }
        setUpFilterBadge(binding)
        setUpSearchField(binding)
        setUpSuggestions(binding)
        setUpResults(binding)
    }

    /**
     * The search view puts back its own text and whether it was open only now, after
     * onViewCreated, so what the screen shows is settled here.
     */
    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        val binding = binding ?: return
        // A photo search comes back with a query for the photo, like a typed search.
        store.photoSearchQuery?.let { fromPhoto ->
            query = fromPhoto
            typed = fromPhoto
            store.photoSearchQuery = null
        }
        val searchView = binding.shp06SearchView
        closeSearch?.isEnabled = searchView.isShowing
        if (searchView.isShowing) {
            typed = searchView.text.toString()
        } else if (arguments?.getBoolean(ShopArgs.EXPAND) == true && !startHandled) {
            // The search button on the home screen opens the search ready to type in.
            searchView.post { if (this.binding === binding) searchView.show() }
        }
        startHandled = true
        showTyped()
        showSuggestions()
        showResults()
    }

    override fun onDestroyView() {
        binding = null
        results = null
        suggestions = null
        filterBadge = null
        closeSearch = null
        super.onDestroyView()
    }

    /** SRF-07: the number of filters that are on, as a badge on the filter button. */
    @OptIn(ExperimentalBadgeUtils::class)
    private fun setUpFilterBadge(binding: ViewsShopSearchBinding) {
        val context = binding.root.context
        val badge = BadgeDrawable.create(context).apply {
            backgroundColor = context.themeColor(MaterialR.attr.colorTertiary)
            badgeTextColor = context.themeColor(MaterialR.attr.colorOnTertiary)
            // The button is larger than its icon: the badge sits on the icon's corner.
            horizontalOffset = context.dp(23)
            verticalOffset = context.dp(26)
            isVisible = false
        }
        filterBadge = badge
        binding.shp06Filters.doOnLayout { BadgeUtils.attachBadgeDrawable(badge, it) }
    }

    private fun setUpSearchField(binding: ViewsShopSearchBinding) {
        val searchBar = binding.shp06SearchField
        val searchView = binding.shp06SearchView

        searchBar.setOnMenuItemClickListener { item ->
            when (item.itemId) {
                // Emptying the field of the closed search shows everything again.
                R.id.shp_06_clear -> {
                    typed = ""
                    query = ""
                    showTyped()
                    showResults()
                }
                R.id.shp_06_photo -> searchByPhoto()
            }
            true
        }

        // The open search view has its own button that empties the field, so it takes only the camera.
        searchView.inflateMenu(R.menu.views_shop_search_bar)
        searchView.setOnMenuItemClickListener { item ->
            if (item.itemId == R.id.shp_06_photo) searchByPhoto()
            true
        }
        searchView.editText.doAfterTextChanged { text ->
            // The search view empties its field when it closes; that is not the user typing.
            if (searchView.isShowing) {
                typed = text?.toString().orEmpty()
                showSuggestions()
            }
        }
        searchView.editText.setOnEditorActionListener { field, _, _ ->
            submit(field.text.toString())
            true
        }

        val closeSearch = object : OnBackPressedCallback(false) {
            override fun handleOnBackPressed() = searchView.hide()
        }
        this.closeSearch = closeSearch
        requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, closeSearch)
        searchView.addTransitionListener { _, _, newState ->
            val open = newState == SearchView.TransitionState.SHOWING || newState == SearchView.TransitionState.SHOWN
            closeSearch.isEnabled = open
            // The search bar shows what the field held when the search view closed.
            if (!open) showTyped()
        }
    }

    private fun setUpSuggestions(binding: ViewsShopSearchBinding) {
        val adapter = SearchSuggestionsAdapter(
            onPick = ::submit,
            onFillIn = { text ->
                val field = binding.shp06SearchView.editText
                field.setText("$text ")
                field.setSelection(field.text.length)
            },
            onForget = history::forget,
        )
        suggestions = adapter
        val list = binding.shp06Suggestions
        list.adapter = adapter
        // The list scrolls clear of the keyboard and the navigation bar.
        ViewCompat.setOnApplyWindowInsetsListener(list) { _, insets ->
            val bottom = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.ime()).bottom
            list.updatePadding(bottom = bottom)
            insets
        }
        store.recentSearches.observe(viewLifecycleOwner) { showSuggestions() }
        history.forgotten.observe(viewLifecycleOwner) { showSuggestions() }
    }

    private fun setUpResults(binding: ViewsShopSearchBinding) {
        val adapter = SearchResultsAdapter(
            store = store,
            onOpenProduct = { number -> navigator.open(ShopScreen.Details(number, "search")) },
            onRemoveFilter = { filter ->
                if (filter is ActiveFilter.Query) {
                    query = ""
                    typed = ""
                    showTyped()
                } else {
                    filters = filters.without(filter)
                }
                showResults()
            },
            onClearAll = {
                filters = SearchFilters()
                query = ""
                typed = ""
                showTyped()
                showResults()
            },
        )
        results = adapter
        val list = binding.shp06Results
        val context = list.context
        // A card is at least 156dp wide, and has 6dp of space on each side.
        list.layoutManager = AdaptiveGridLayoutManager(context, context.dp(156 + 12), adapter::isFullWidth)
        list.addItemDecoration(ResultSpacing())
        list.adapter = adapter
        // A heart pressed on another screen shows here.
        store.favorites.observe(viewLifecycleOwner) { showResults() }
    }

    /** Makes [text] the search: the results change, and the search is remembered as a recent one. */
    private fun submit(text: String) {
        query = text.trim()
        typed = query
        history.record(store, query)
        showTyped()
        showResults()
        binding?.shp06SearchView?.hide()
    }

    private fun searchByPhoto() {
        val searchView = binding?.shp06SearchView ?: return
        // The camera opens over the closed search, so the search is closed when the user comes back.
        if (searchView.isShowing) {
            searchView.clearFocusAndHideKeyboard()
            searchView.setVisible(false)
        }
        navigator.open(ShopScreen.PhotoSearch)
    }

    /** Shows [typed] in the search bar, with the button that empties it when there is something. */
    private fun showTyped() {
        val searchBar = binding?.shp06SearchField ?: return
        searchBar.setText(typed)
        searchBar.menu.findItem(R.id.shp_06_clear).isVisible = typed.isNotEmpty()
    }

    private fun showSuggestions() {
        suggestions?.submitList(suggestionRows(typed, history.recent(store)))
    }

    private fun showResults() {
        results?.submitList(resultRows(query, filters, store.favoriteNumbers))
        filterBadge?.let { badge ->
            val count = filters.activeCount
            badge.isVisible = count > 0
            if (count > 0) badge.number = count
        }
    }

    private companion object {
        const val FILTERS_TAG = "filters"
        const val STATE_QUERY = "query"
        const val STATE_TYPED = "typed"
        const val STATE_FILTERS = "filters"
        const val STATE_START_HANDLED = "startHandled"
    }
}
