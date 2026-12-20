package io.rrmobile.demo.views.shop.listing

import android.os.Bundle
import android.view.View
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.isVisible
import androidx.core.view.updatePadding
import androidx.recyclerview.widget.ConcatAdapter
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.chip.Chip
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopListingBinding
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.shop.ShopArgs
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.shop.ShopScreen
import io.rrmobile.demo.views.shop.home.ProductCardAdapter
import io.rrmobile.demo.views.shop.home.ProductGridSpacing
import io.rrmobile.demo.views.shop.home.showBagBadge
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * SHP-05: product listing, the same as ProductListingScreen in the Compose shop.
 *
 * Filter chips, a sort menu (OVL-04), a grid and list switch (BTN-10), pull to refresh (SCR-10),
 * a grid (SCR-04) or a list (SCR-01) of products with wishlist hearts (BTN-03), and more
 * products loading when the end is reached (PRG-02).
 *
 * The category comes in the argument [ShopArgs.CATEGORY_ID]; without it the listing shows all
 * products.
 */
class ProductListingFragment : ShopFragment(R.layout.views_shop_listing) {

    override val screenName: String get() = "listing"

    private val categoryId: String? get() = arguments?.getString(ShopArgs.CATEGORY_ID)

    private var sort = Sort.Recommended
    private var filters = emptySet<Filter>()
    private var gridMode = true

    /** How many products are shown; more appear each time the end is reached. */
    private var shown = PAGE
    private var sortMenuOpen = false

    private var binding: ViewsShopListingBinding? = null
    private var sortMenu: SortMenu? = null
    private var gridAdapter: ProductCardAdapter? = null
    private var listAdapter: ProductRowAdapter? = null
    private var gridLoading: LoadingMoreAdapter? = null
    private var listLoading: LoadingMoreAdapter? = null

    /** The products and the spinner after them, for each of the two layouts. */
    private var gridItems: ConcatAdapter? = null
    private var listItems: ConcatAdapter? = null

    private val finishRefresh = Runnable {
        shown = PAGE
        show(toTop = true)
        binding?.shp05Refresh?.isRefreshing = false
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) {
            sort = Sort.entries[savedInstanceState.getInt(STATE_SORT)]
            filters = savedInstanceState.getIntArray(STATE_FILTERS)?.map { Filter.entries[it] }?.toSet().orEmpty()
            gridMode = savedInstanceState.getBoolean(STATE_GRID, true)
            shown = savedInstanceState.getInt(STATE_SHOWN, PAGE)
            sortMenuOpen = savedInstanceState.getBoolean(STATE_MENU)
        }
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopListingBinding.bind(view)
        this.binding = binding
        applyWindowInsets(binding.root, top = binding.shp05AppBar, bottom = null)
        // The products scroll behind the navigation bar and end above it.
        val grid = binding.shp05Grid
        val list = binding.shp05List
        val bottomPadding = grid.paddingBottom
        ViewCompat.setOnApplyWindowInsetsListener(binding.shp05Content) { _, insets ->
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout())
            grid.updatePadding(bottom = bottomPadding + bars.bottom)
            list.updatePadding(bottom = bottomPadding + bars.bottom)
            insets
        }

        val toolbar = binding.shp05Toolbar
        toolbar.title = categoryId?.let { ShopData.category(it).name } ?: "All products"
        toolbar.setNavigationOnClickListener { navigator.back() }
        toolbar.setOnMenuItemClickListener { item ->
            when (item.itemId) {
                // The bag button only shows the count here, as in the Compose shop.
                R.id.shp_05_bag -> Unit
                R.id.views_action_settings -> (requireActivity() as ViewsBaseActivity).openSettings()
                else -> return@setOnMenuItemClickListener false
            }
            true
        }
        showBagBadge(toolbar, R.id.shp_05_bag)

        for (filter in Filter.entries) {
            val chip = binding.chip(filter)
            chip.isChecked = filter in filters
            chip.setOnCheckedChangeListener { _, checked -> setFilter(filter, checked) }
        }
        binding.shp05Sort.setOnClickListener { openSortMenu() }
        binding.shp05Layout.check(if (gridMode) R.id.shp_05_layout_grid else R.id.shp_05_layout_list)
        binding.shp05Layout.addOnButtonCheckedListener { _, id, checked ->
            if (checked) setGridMode(id == R.id.shp_05_layout_grid)
        }
        binding.shp05EmptyClear.setOnClickListener { clearFilters() }

        val context = requireContext()
        val openProduct: (Product) -> Unit = { navigator.open(ShopScreen.Details(it.number, FROM)) }
        val gridAdapter = ProductCardAdapter(store, onOpen = openProduct)
        val listAdapter = ProductRowAdapter(store, openProduct)
        val gridLoading = LoadingMoreAdapter(::loadMore)
        val listLoading = LoadingMoreAdapter(::loadMore)
        this.gridAdapter = gridAdapter
        this.listAdapter = listAdapter
        this.gridLoading = gridLoading
        this.listLoading = listLoading

        // As many columns as fit, each at least 156 dp wide, with 12 dp between them.
        val columns = ((resources.configuration.screenWidthDp - 32 + 12) / (156 + 12)).coerceAtLeast(1)
        grid.layoutManager = GridLayoutManager(context, columns).apply {
            spanSizeLookup = object : GridLayoutManager.SpanSizeLookup() {
                // The spinner at the end is as wide as the grid.
                override fun getSpanSize(position: Int): Int = if (position >= gridAdapter.itemCount) columns else 1
            }
        }
        grid.addItemDecoration(ProductGridSpacing(gap = context.dp(12), below = context.dp(4)))
        gridItems = ConcatAdapter(gridAdapter, gridLoading)
        listItems = ConcatAdapter(listAdapter, listLoading)

        val refresh = binding.shp05Refresh
        refresh.setColorSchemeColors(context.themeColor(androidx.appcompat.R.attr.colorPrimary))
        refresh.setProgressBackgroundColorSchemeColor(context.themeColor(MaterialR.attr.colorSurfaceContainerHigh))
        // The refresh layout holds three views, so it is told which of them the user is scrolling.
        refresh.setOnChildScrollUpCallback { _, _ ->
            when {
                grid.isVisible -> grid.canScrollVertically(-1)
                list.isVisible -> list.canScrollVertically(-1)
                else -> false
            }
        }
        refresh.setOnRefreshListener { refresh.postDelayed(finishRefresh, REFRESH_MS) }

        show()
        store.favorites.observe(viewLifecycleOwner) {
            gridAdapter.favoritesChanged()
            listAdapter.favoritesChanged()
        }
        // The sort menu was open when the screen was made again.
        if (sortMenuOpen) binding.shp05Sort.post { if (sortMenuOpen) openSortMenu() }
    }

    /** What the category, the filters and the sort leave, in order. */
    private fun products(): List<Product> {
        val category = categoryId
        return sort.apply(
            ShopData.products
                .filter { category == null || it.categoryId == category }
                .filter { product -> filters.all { it.allows(product) } },
        )
    }

    /** Shows the state: the count, the sort, the products or the empty notice, and the spinner. */
    private fun show(toTop: Boolean = false) {
        val binding = binding ?: return
        val all = products()
        val visible = all.take(shown)
        val hasMore = shown < all.size
        binding.shp05Count.text = "${all.size} items"
        binding.shp05Sort.text = sort.label

        binding.shp05Empty.isVisible = all.isEmpty()
        showLayout(binding.shp05Grid, gridItems, all.isNotEmpty() && gridMode)
        showLayout(binding.shp05List, listItems, all.isNotEmpty() && !gridMode)
        val shownList = if (gridMode) binding.shp05Grid else binding.shp05List

        val scrollUp = if (toTop) Runnable { shownList.scrollToPosition(0) } else null
        gridAdapter?.submitList(visible, if (gridMode) scrollUp else null)
        listAdapter?.submitList(visible, if (gridMode) null else scrollUp)
        gridLoading?.visible = hasMore
        listLoading?.visible = hasMore
    }

    /**
     * Shows or hides one of the two layouts. A hidden layout has no adapter, so its spinner
     * cannot load more, and it starts from the top when it is shown again.
     */
    private fun showLayout(recycler: RecyclerView, items: ConcatAdapter?, visible: Boolean) {
        recycler.isVisible = visible
        if (visible && recycler.adapter == null) recycler.adapter = items
        if (!visible && recycler.adapter != null) recycler.adapter = null
    }

    private fun setFilter(filter: Filter, on: Boolean) {
        val changed = if (on) filters + filter else filters - filter
        if (changed == filters) return
        filters = changed
        shown = PAGE
        show(toTop = true)
    }

    private fun setSort(sort: Sort) {
        this.sort = sort
        shown = PAGE
        show(toTop = true)
    }

    private fun setGridMode(grid: Boolean) {
        if (gridMode == grid) return
        gridMode = grid
        show()
    }

    /** "Reset filters and sort" of the sort menu. */
    private fun reset() {
        sort = Sort.Recommended
        shown = PAGE
        if (filters.isEmpty()) show(toTop = true) else clearFilters()
    }

    private fun clearFilters() {
        val binding = binding ?: return
        filters = emptySet()
        // The chips' listeners find the filters cleared already, and change nothing.
        for (filter in Filter.entries) binding.chip(filter).isChecked = false
        show(toTop = true)
    }

    private fun ViewsShopListingBinding.chip(filter: Filter): Chip = when (filter) {
        Filter.Sale -> shp05FilterSale
        Filter.New -> shp05FilterNew
        Filter.Under100 -> shp05FilterUnder100
    }

    private fun loadMore() {
        if (shown >= products().size) return
        shown += PAGE
        show()
    }

    private fun openSortMenu() {
        val binding = binding ?: return
        if (sortMenu != null) return
        sortMenuOpen = true
        sortMenu = SortMenu(
            context = requireContext(),
            anchor = binding.shp05Sort,
            chosen = sort,
            onSort = ::setSort,
            onReset = ::reset,
            onDismiss = {
                sortMenu = null
                sortMenuOpen = false
            },
        ).also { it.show() }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(STATE_SORT, sort.ordinal)
        outState.putIntArray(STATE_FILTERS, filters.map { it.ordinal }.toIntArray())
        outState.putBoolean(STATE_GRID, gridMode)
        outState.putInt(STATE_SHOWN, shown)
        outState.putBoolean(STATE_MENU, sortMenuOpen)
    }

    override fun onDestroyView() {
        // The menu stays "open" in the state, so it comes back with the view.
        sortMenu?.close()
        sortMenu = null
        binding?.shp05Refresh?.removeCallbacks(finishRefresh)
        binding?.shp05Grid?.adapter = null
        binding?.shp05List?.adapter = null
        binding = null
        gridAdapter = null
        listAdapter = null
        gridLoading = null
        listLoading = null
        gridItems = null
        listItems = null
        super.onDestroyView()
    }

    private companion object {
        /** How many products appear at first, and how many more each time the end is reached. */
        const val PAGE = 8
        const val FROM = "listing"
        const val REFRESH_MS = 1200L
        const val STATE_SORT = "sort"
        const val STATE_FILTERS = "filters"
        const val STATE_GRID = "grid"
        const val STATE_SHOWN = "shown"
        const val STATE_MENU = "sortMenu"
    }
}
