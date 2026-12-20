package io.rrmobile.demo.views.shop.home

import android.os.Bundle
import android.os.Parcelable
import android.view.View
import androidx.core.os.BundleCompat
import androidx.recyclerview.widget.ConcatAdapter
import androidx.recyclerview.widget.GridLayoutManager
import com.google.android.material.carousel.CarouselLayoutManager
import com.google.android.material.carousel.CarouselSnapHelper
import com.google.android.material.carousel.MultiBrowseCarouselStrategy
import com.google.android.material.chip.Chip
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopHomeBinding
import io.rrmobile.demo.databinding.ViewsShopHomeCategoryBinding
import io.rrmobile.demo.databinding.ViewsShopHomeHeaderBinding
import io.rrmobile.demo.shop.ShopTab
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.shop.ShopScreen
import io.rrmobile.demo.views.shop.components.ShopTabs
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.loadImage

private val heroes = listOf(
    Hero(slot = "hero-01", kicker = "New season", title = "The evening edit", categoryId = "dresses", id = R.id.shp_04_hero_0),
    Hero(slot = "hero-02", kicker = "Carry it all", title = "Bags that work", categoryId = "bags", id = R.id.shp_04_hero_1),
    Hero(slot = "hero-03", kicker = "Summer shade", title = "Sunglasses", categoryId = "sunglasses", id = R.id.shp_04_hero_2),
)

/** The view ID of each category's chip. */
private val categoryChipIds = mapOf(
    "dresses" to R.id.shp_04_category_dresses,
    "shirts" to R.id.shp_04_category_shirts,
    "shoes" to R.id.shp_04_category_shoes,
    "bags" to R.id.shp_04_category_bags,
    "sunglasses" to R.id.shp_04_category_sunglasses,
    "jewellery" to R.id.shp_04_category_jewellery,
)

/**
 * SHP-04: shop home, the same as ShopHomeScreen in the Compose shop.
 *
 * A top bar with search and a bag badge (NAV-01, SRF-07), a hero carousel (SCR-09), category
 * filter chips (SEL-08), a "New in" row inside the vertical grid (SCR-03 in SCR-04), a promo
 * banner, a product grid of network images (GFX-03) and the bottom bar (NAV-06).
 */
class ShopHomeFragment : ShopFragment(R.layout.views_shop_home) {

    override val screenName: String get() = "home"

    /** The category the grid is narrowed to, or null for all. */
    private var selectedCategory: String? = null

    /** Where the carousel and the "New in" row were left. A list inside a list does not keep this itself. */
    private var heroPosition = 0
    private var newInScroll: Parcelable? = null

    private var header: ViewsShopHomeHeaderBinding? = null
    private var heroSnap: CarouselSnapHelper? = null
    private var gridAdapter: ProductCardAdapter? = null

    /** The chip of each category; the "All" chip is under null. */
    private val chips = mutableMapOf<String?, Chip>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) {
            selectedCategory = savedInstanceState.getString(STATE_CATEGORY)
            heroPosition = savedInstanceState.getInt(STATE_HERO)
            newInScroll = BundleCompat.getParcelable(savedInstanceState, STATE_NEW_IN, Parcelable::class.java)
        }
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopHomeBinding.bind(view)
        applyWindowInsets(binding.root, top = binding.shp04AppBar, bottom = null)

        binding.shp04Toolbar.setNavigationOnClickListener { navigator.back() }
        binding.shp04Toolbar.setOnMenuItemClickListener { item ->
            when (item.itemId) {
                R.id.shp_04_search -> navigator.showTab(ShopTab.Search, expandSearch = true)
                R.id.shp_04_bag -> navigator.openBag()
                R.id.views_action_settings -> (requireActivity() as ViewsBaseActivity).openSettings()
                else -> return@setOnMenuItemClickListener false
            }
            true
        }
        showBagBadge(binding.shp04Toolbar, R.id.shp_04_bag)
        ShopTabs.bind(binding.shpTabs.root, ShopTab.Home, this)

        val grid = binding.shp04
        grid.layoutManager = GridLayoutManager(requireContext(), COLUMNS).apply {
            spanSizeLookup = object : GridLayoutManager.SpanSizeLookup() {
                // The header is as wide as the grid.
                override fun getSpanSize(position: Int): Int = if (position == 0) COLUMNS else 1
            }
        }
        grid.addItemDecoration(ProductGridSpacing(gap = requireContext().dp(12), below = requireContext().dp(4)))

        val header = ViewsShopHomeHeaderBinding.inflate(layoutInflater, grid, false)
        this.header = header
        setUpHeader(header)
        val gridAdapter = ProductCardAdapter(store) { open(it, "home-grid") }
        this.gridAdapter = gridAdapter
        grid.adapter = ConcatAdapter(HeaderAdapter(header.root), gridAdapter)

        showCategory()
        store.favorites.observe(viewLifecycleOwner) {
            gridAdapter.favoritesChanged()
            (header.shp04NewIn.adapter as? ProductCardAdapter)?.favoritesChanged()
        }
    }

    private fun setUpHeader(header: ViewsShopHomeHeaderBinding) {
        val context = requireContext()
        header.shp04Greeting.text =
            if (store.signedIn) "Hello, ${ShopAccount.customer.firstName}." else "Hello, guest."

        val carousel = CarouselLayoutManager(MultiBrowseCarouselStrategy())
        header.shp04Hero.layoutManager = carousel
        header.shp04Hero.adapter = HeroAdapter(heroes) { navigator.open(ShopScreen.Listing(it.categoryId)) }
        // A fling stops with a card at the start, as the Compose carousel does.
        heroSnap = CarouselSnapHelper().also { it.attachToRecyclerView(header.shp04Hero) }
        if (heroPosition > 0) carousel.scrollToPosition(heroPosition)

        chips.clear()
        chips[null] = header.shp04CategoryAll
        header.shp04CategoryAll.setOnClickListener { select(null) }
        for (category in ShopData.categories) {
            val item = ViewsShopHomeCategoryBinding.inflate(layoutInflater, header.shp04CategoryRow, true)
            val chip = item.shp04Category
            categoryChipIds[category.id]?.let { chip.id = it }
            chip.text = category.name
            // A press on the chosen category goes back to all.
            chip.setOnClickListener { select(if (selectedCategory == category.id) null else category.id) }
            item.shp04CategoryPhoto.loadImage(DemoImages.url(category.imageSlot))
            chips[category.id] = chip
        }

        header.shp04SeeNew.setOnClickListener { navigator.open(ShopScreen.Listing()) }
        val newIn = ProductCardAdapter(store, cardWidth = context.dp(150)) { open(it, "home-new") }
        newIn.submitList(ShopData.products.filter { it.isNew })
        header.shp04NewIn.adapter = newIn
        header.shp04NewIn.addItemDecoration(RowSpacing(context.dp(12)))
        newInScroll?.let { header.shp04NewIn.layoutManager?.onRestoreInstanceState(it) }

        header.shp04BannerPhoto.loadImage(DemoImages.url("banner-01"))
        val openSale = View.OnClickListener { navigator.open(ShopScreen.Listing("shirts")) }
        header.shp04Banner.setOnClickListener(openSale)
        header.shp04BannerButton.setOnClickListener(openSale)

        header.shp04SeeGrid.setOnClickListener { navigator.open(ShopScreen.Listing(selectedCategory)) }
    }

    private fun select(category: String?) {
        selectedCategory = category
        showCategory()
    }

    /** Marks the chosen chip, and shows that category's title and products. */
    private fun showCategory() {
        val category = selectedCategory
        for ((id, chip) in chips) chip.isChecked = id == category
        header?.shp04GridTitle?.text = if (category == null) "For you" else ShopData.category(category).name
        gridAdapter?.submitList(ShopData.featured.filter { category == null || it.categoryId == category })
    }

    private fun open(product: Product, from: String) {
        navigator.open(ShopScreen.Details(product.number, from))
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        rememberScroll()
        outState.putString(STATE_CATEGORY, selectedCategory)
        outState.putInt(STATE_HERO, heroPosition)
        outState.putParcelable(STATE_NEW_IN, newInScroll)
    }

    override fun onDestroyView() {
        rememberScroll()
        header = null
        heroSnap = null
        gridAdapter = null
        chips.clear()
        super.onDestroyView()
    }

    /** Notes where the two horizontal lists are, while their views exist. */
    private fun rememberScroll() {
        val header = header ?: return
        val carousel = header.shp04Hero.layoutManager ?: return
        heroSnap?.findSnapView(carousel)?.let { heroPosition = carousel.getPosition(it) }
        newInScroll = header.shp04NewIn.layoutManager?.onSaveInstanceState()
    }

    private companion object {
        const val COLUMNS = 2
        const val STATE_CATEGORY = "category"
        const val STATE_HERO = "hero"
        const val STATE_NEW_IN = "newIn"
    }
}
