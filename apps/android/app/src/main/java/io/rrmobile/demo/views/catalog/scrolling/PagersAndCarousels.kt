package io.rrmobile.demo.views.catalog.scrolling

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import androidx.core.view.children
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.LinearSnapHelper
import androidx.recyclerview.widget.PagerSnapHelper
import androidx.recyclerview.widget.RecyclerView
import androidx.viewpager.widget.PagerAdapter
import androidx.viewpager2.adapter.FragmentStateAdapter
import androidx.viewpager2.widget.MarginPageTransformer
import androidx.viewpager2.widget.ViewPager2
import com.google.android.material.carousel.CarouselLayoutManager
import com.google.android.material.carousel.CarouselSnapHelper
import com.google.android.material.carousel.CarouselStrategy
import com.google.android.material.carousel.FullScreenCarouselStrategy
import com.google.android.material.carousel.HeroCarouselStrategy
import com.google.android.material.carousel.MaskableFrameLayout
import com.google.android.material.carousel.MultiBrowseCarouselStrategy
import com.google.android.material.carousel.UncontainedCarouselStrategy
import com.google.android.material.tabs.TabLayoutMediator
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatScrBinding
import io.rrmobile.demo.databinding.ViewsCatScrCarouselItemBinding
import io.rrmobile.demo.databinding.ViewsCatScrPageBinding
import io.rrmobile.demo.databinding.ViewsCatScrPagePaddedBinding
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.loadImage
import io.rrmobile.demo.views.ui.themeColor
import androidx.appcompat.R as AppCompatR

private const val PageCount = 5

// SCR-08: ViewPager2.

/** The pages of the horizontal pager: plain views, made and reused as the rows of a list are. */
private class PageViewsAdapter : RecyclerView.Adapter<PageViewsAdapter.Holder>() {

    class Holder(val binding: ViewsCatScrPageBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = PageCount

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatScrPageBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.binding.scrPage.text = "Page ${position + 1}"
        holder.binding.scrPage.tone = position
    }
}

/** One page of the vertical pager: a fragment that shows its page number. */
class ScrollingPageFragment : Fragment(R.layout.views_cat_scr_page_padded) {

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val page = requireArguments().getInt(ARG_PAGE)
        val binding = ViewsCatScrPagePaddedBinding.bind(view)
        binding.scrPage.text = "Page ${page + 1}"
        binding.scrPage.tone = page
    }

    companion object {
        private const val ARG_PAGE = "page"

        fun create(page: Int): ScrollingPageFragment = ScrollingPageFragment().apply { arguments = Bundle().apply { putInt(ARG_PAGE, page) } }
    }
}

/** The pages of the vertical pager. They live as long as the section's view does. */
private class PageFragmentsAdapter(owner: Fragment) : FragmentStateAdapter(owner.childFragmentManager, owner.viewLifecycleOwner.lifecycle) {
    override fun getItemCount(): Int = PageCount
    override fun createFragment(position: Int): Fragment = ScrollingPageFragment.create(position)
}

internal fun setUpPagers(binding: ViewsCatScrBinding, owner: Fragment) {
    val context = binding.root.context

    val horizontal = binding.scr08Horizontal
    horizontal.adapter = PageViewsAdapter()
    horizontal.offscreenPageLimit = 1
    horizontal.setPageTransformer(MarginPageTransformer(context.dp(12)))
    // The pager is a RecyclerView inside. Padding on that list, which its pages may draw into,
    // lets the edges of the neighbors show.
    (horizontal.getChildAt(0) as RecyclerView).apply {
        setPadding(context.dp(32), 0, context.dp(32), 0)
        clipToPadding = false
    }
    // The dots are the tabs of a TabLayout with no text: the mediator keeps them in step with the pager.
    TabLayoutMediator(binding.scr08HorizontalDots, horizontal) { tab, position ->
        tab.contentDescription = "Page ${position + 1} of $PageCount"
    }.attach()

    val vertical = binding.scr08Vertical
    vertical.adapter = PageFragmentsAdapter(owner)
    // A TabLayout cannot stand upright, so the dots at the side are plain views.
    val dots = binding.scr08VerticalDots
    vertical.registerOnPageChangeCallback(object : ViewPager2.OnPageChangeCallback() {
        override fun onPageSelected(position: Int) = showDots(dots, position)
    })
    showDots(dots, vertical.currentItem)
}

private fun showDots(dots: LinearLayout, page: Int) {
    dots.children.forEachIndexed { index, dot -> dot.isSelected = index == page }
    dots.contentDescription = "Page ${page + 1} of $PageCount"
}

// SCR-09: carousels.

private class PhotosAdapter(
    private val products: List<Product>,
    private val angle: Char,
    private val widthDp: Int,
) : RecyclerView.Adapter<PhotosAdapter.Holder>() {

    class Holder(val binding: ViewsCatScrCarouselItemBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = products.size

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val binding = ViewsCatScrCarouselItemBinding.inflate(LayoutInflater.from(parent.context), parent, false)
        binding.root.layoutParams.width = if (widthDp == Fill) Fill else parent.context.dp(widthDp)
        return Holder(binding)
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val product = products[position]
        holder.binding.scr09Photo.loadImage(DemoImages.product(product.number, angle))
        holder.binding.scr09Photo.contentDescription = product.name
    }
}

/** The carousels of the row, with the strategy each one shows. The layout gives each its layout manager. */
private fun carousels(binding: ViewsCatScrBinding): List<RecyclerView> =
    listOf(binding.scr09MultiBrowse, binding.scr09Uncontained, binding.scr09Hero, binding.scr09FullScreen)

internal fun setUpCarousels(binding: ViewsCatScrBinding, state: ScrollingState) {
    val products = ShopData.products.take(8)

    fun setUp(list: RecyclerView, strategy: CarouselStrategy, angle: Char, widthDp: Int, snap: Boolean) {
        val manager = list.layoutManager as CarouselLayoutManager
        manager.setCarouselStrategy(strategy)
        // Two things the library gets wrong, and what puts them right. It reads carousel_alignment
        // from the layout as the orientation too, so a carousel aligned to the center there comes
        // out vertical: say the orientation again. And it prepares a strategy only when the layout
        // manager is attached to its list, so one that is set afterwards has no sizes for its
        // small items and the first layout fails: take the layout manager off and put it back.
        manager.orientation = CarouselLayoutManager.HORIZONTAL
        list.layoutManager = null
        list.layoutManager = manager
        list.adapter = PhotosAdapter(products, angle, widthDp)
        // A fling stops with an item in its place, not between two.
        if (snap) CarouselSnapHelper().attachToRecyclerView(list)
        // The carousel does not keep its place when the activity is made again, so the section does.
        val place = state.carouselPlaces[list.id] ?: 0
        if (place > 0) manager.scrollToPosition(place)
    }

    setUp(binding.scr09MultiBrowse, MultiBrowseCarouselStrategy(), angle = 'a', widthDp = 180, snap = false)
    setUp(binding.scr09Uncontained, UncontainedCarouselStrategy(), angle = 'b', widthDp = 140, snap = false)
    setUp(binding.scr09Hero, HeroCarouselStrategy(), angle = 'c', widthDp = 180, snap = true)
    setUp(binding.scr09FullScreen, FullScreenCarouselStrategy(), angle = 'a', widthDp = Fill, snap = true)
}

/** Keeps the item each carousel shows in full, before its views go away. */
internal fun saveCarousels(binding: ViewsCatScrBinding, state: ScrollingState) {
    for (list in carousels(binding)) {
        // The first of the widest items: the carousel shrinks the others with their masks.
        val front = list.children.maxByOrNull { (it as MaskableFrameLayout).maskRectF.width() } ?: continue
        val position = list.getChildAdapterPosition(front)
        if (position != RecyclerView.NO_POSITION) state.carouselPlaces[list.id] = position
    }
}

// SCR-V03: the first ViewPager, with its two strips of titles.

private class TitledPagesAdapter : PagerAdapter() {

    private val titles = listOf("First", "Second", "Third")

    override fun getCount(): Int = titles.size

    override fun getPageTitle(position: Int): CharSequence = titles[position]

    override fun isViewFromObject(view: View, page: Any): Boolean = view === page

    override fun instantiateItem(container: ViewGroup, position: Int): Any {
        val binding = ViewsCatScrPagePaddedBinding.inflate(LayoutInflater.from(container.context), container, false)
        binding.scrPage.text = "Page ${position + 1}"
        binding.scrPage.tone = position
        container.addView(binding.root)
        return binding.root
    }

    override fun destroyItem(container: ViewGroup, position: Int, page: Any) = container.removeView(page as View)
}

internal fun setUpFirstPagers(binding: ViewsCatScrBinding) {
    binding.scrV03TitlePager.adapter = TitledPagesAdapter()
    binding.scrV03TabPager.adapter = TitledPagesAdapter()
    binding.scrV03TabStrip.tabIndicatorColor =
        binding.root.context.themeColor(AppCompatR.attr.colorPrimary)
}

// SCR-V06: lists that settle on a card.

internal fun setUpSnapping(binding: ViewsCatScrBinding) {
    // Each card is as wide as the list, so the list moves one card at a time.
    binding.scrV06Pager.adapter = BlocksAdapter(itemId = R.id.scr_v06_tile, count = 10, label = { "Card ${it + 1}" })
    PagerSnapHelper().attachToRecyclerView(binding.scrV06Pager)

    binding.scrV06Linear.adapter = BlocksAdapter(itemId = R.id.scr_v06_tile, count = 10, width = { 160 }, label = { "Card ${it + 1}" })
    LinearSnapHelper().attachToRecyclerView(binding.scrV06Linear)
}
