package io.rrmobile.demo.views.shop.details

import android.content.res.ColorStateList
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.LayerDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.RadioButton
import androidx.annotation.OptIn
import androidx.appcompat.content.res.AppCompatResources
import androidx.compose.ui.graphics.toArgb
import androidx.core.view.children
import androidx.core.view.doOnLayout
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import androidx.recyclerview.widget.RecyclerView
import androidx.transition.ChangeBounds
import androidx.transition.TransitionManager
import androidx.viewpager2.widget.ViewPager2
import com.google.android.material.badge.BadgeDrawable
import com.google.android.material.badge.BadgeUtils
import com.google.android.material.badge.ExperimentalBadgeUtils
import com.google.android.material.chip.Chip
import com.google.android.material.snackbar.Snackbar
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopDetailsBinding
import io.rrmobile.demo.databinding.ViewsShopDetailsReviewBinding
import io.rrmobile.demo.databinding.ViewsShopProductCardBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.shop.data.Product
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.shop.data.formatPrice
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.shop.ShopArgs
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.shop.ShopScreen
import io.rrmobile.demo.views.shop.ShopStore
import io.rrmobile.demo.views.shop.components.ShopViews
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.loadImage
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * SHP-07: product details, the same as ProductDetailsScreen in the Compose shop.
 *
 * A photo pager with dots (SCR-08) whose photos zoom, pan and rotate (GES-06), a product video
 * (PLC-05), colour and size pickers, a quantity stepper that animates its number (ANI-02), an
 * expanding description (ANI-05), reviews, a bar at the bottom that stays put (NAV-05), an
 * "added" snackbar with an action (OVL-13) and a size guide in a web view (PLC-03).
 *
 * The product's number comes in [ShopArgs.PRODUCT_NUMBER]. [ShopArgs.FROM] names the picture the
 * user tapped to get here; it is there for moving that picture into this screen (ANI-07), which
 * this screen does not do.
 */
class ProductDetailsFragment : ShopFragment(R.layout.views_shop_details) {

    override val screenName: String get() = "details"

    private lateinit var product: Product

    // What the user chose. It outlives the view, and the activity when a setting changes.
    private var colorIndex = 0
    private var size: String? = null
    private var quantity = 1
    private var descriptionExpanded = false

    private var binding: ViewsShopDetailsBinding? = null
    private var video: ProductVideo? = null
    private var snackbar: Snackbar? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        product = ShopData.product(arguments?.getInt(ShopArgs.PRODUCT_NUMBER) ?: 1)
        // A product with one size needs no choice.
        size = product.sizes.singleOrNull()
        if (savedInstanceState != null) {
            colorIndex = savedInstanceState.getInt(STATE_COLOR).coerceIn(0, product.colors.lastIndex)
            size = savedInstanceState.getString(STATE_SIZE)?.takeIf { it in product.sizes } ?: size
            quantity = savedInstanceState.getInt(STATE_QUANTITY, 1).coerceIn(1, ShopStore.MAX_QUANTITY)
            descriptionExpanded = savedInstanceState.getBoolean(STATE_DESCRIPTION)
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(STATE_COLOR, colorIndex)
        outState.putString(STATE_SIZE, size)
        outState.putInt(STATE_QUANTITY, quantity)
        outState.putBoolean(STATE_DESCRIPTION, descriptionExpanded)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopDetailsBinding.bind(view)
        this.binding = binding
        applyWindowInsets(binding.root, top = binding.shp07AppBar, bottom = binding.shp07BottomBar)

        setUpTopBar(binding)
        setUpPhotos(binding)
        showProduct(binding)
        setUpColors(binding)
        setUpSizes(binding)
        setUpQuantity(binding)
        video = ProductVideo(binding.shp07VideoPlayer, binding.shp07VideoPlay)
        setUpDescription(binding)
        showReviews(binding)
        setUpRelated(binding)
        binding.shp07Add.setOnClickListener { addToBag() }
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        // The pager is back on the photo it showed, without telling its listeners.
        binding?.let { showDot(it, it.shp07Photos.currentItem, animate = false) }
    }

    override fun onPause() {
        video?.pause()
        super.onPause()
    }

    override fun onDestroyView() {
        snackbar?.dismiss()
        snackbar = null
        video?.release()
        video = null
        binding = null
        super.onDestroyView()
    }

    /** Back, the wishlist heart, the bag with the number of things in it, and the settings. */
    @OptIn(ExperimentalBadgeUtils::class)
    private fun setUpTopBar(binding: ViewsShopDetailsBinding) {
        val context = binding.root.context
        binding.shp07Toolbar.setNavigationOnClickListener { navigator.back() }
        ShopViews.bindFavorite(binding.shp07Favorite, product.number, store)
        binding.shp07Bag.setOnClickListener { navigator.openBag() }
        binding.viewsActionSettings.setOnClickListener { (requireActivity() as ViewsBaseActivity).openSettings() }

        val badge = BadgeDrawable.create(context).apply {
            backgroundColor = context.themeColor(MaterialR.attr.colorTertiary)
            badgeTextColor = context.themeColor(MaterialR.attr.colorOnTertiary)
            // The badge sits on the corner of the icon, not of the button around it.
            horizontalOffset = context.dp(BADGE_INSET_X)
            verticalOffset = context.dp(BADGE_INSET_Y)
        }
        binding.shp07Bag.doOnLayout { BadgeUtils.attachBadgeDrawable(badge, it) }
        store.bag.observe(viewLifecycleOwner) {
            val count = store.bagCount
            badge.isVisible = count > 0
            if (count > 0) badge.number = count
            binding.shp07Bag.contentDescription = "Bag, $count items"
        }
    }

    /** SCR-08: one photo to a page, and a dot for each under them. */
    private fun setUpPhotos(binding: ViewsShopDetailsBinding) {
        val context = binding.root.context
        // Nearly square in portrait. In landscape that would be taller than the screen, so the
        // height is capped at 60% of the screen height.
        val screen = resources.configuration
        val height = minOf(screen.screenWidthDp / 0.95f, screen.screenHeightDp * 0.6f)
        binding.shp07Photos.updateLayoutParams { this.height = context.dp(height).toInt() }
        binding.shp07Photos.adapter = PhotoPagerAdapter(product)

        val dots = binding.shp07PhotoDots
        repeat(product.photos.size) {
            val dot = View(context)
            dot.setBackgroundResource(R.drawable.views_shop_details_dot)
            dots.addView(
                dot,
                LinearLayout.LayoutParams(context.dp(DOT_SIZE), context.dp(DOT_SIZE)).apply {
                    marginStart = context.dp(3)
                    marginEnd = context.dp(3)
                },
            )
        }
        showDot(binding, 0, animate = false)
        binding.shp07Photos.registerOnPageChangeCallback(object : ViewPager2.OnPageChangeCallback() {
            override fun onPageSelected(position: Int) {
                this@ProductDetailsFragment.binding?.let { showDot(it, position, animate = true) }
            }
        })
    }

    /** Makes the dot of the photo in front wide and dark. The width animates. */
    private fun showDot(binding: ViewsShopDetailsBinding, selected: Int, animate: Boolean) {
        val dots = binding.shp07PhotoDots
        val context = dots.context
        if (animate) TransitionManager.beginDelayedTransition(dots, ChangeBounds().setDuration(DOT_MILLIS))
        for (index in 0 until dots.childCount) {
            val dot = dots.getChildAt(index)
            dot.isSelected = index == selected
            dot.updateLayoutParams { width = context.dp(if (index == selected) DOT_SELECTED_WIDTH else DOT_SIZE) }
        }
    }

    /** The words about the product that never change: tags, brand, name, price and rating. */
    private fun showProduct(binding: ViewsShopDetailsBinding) {
        binding.shp07New.isVisible = product.isNew
        binding.shp07Sale.isVisible = product.onSale
        binding.shp07Brand.text = product.brand
        binding.shp07Name.text = product.name
        ShopViews.bindPrice(binding.shp07Price, product, large = true)
        ShopViews.bindRating(binding.shp07Rating, product.rating, product.reviewCount)
        ShopViews.bindRating(binding.shp07ReviewsRating, product.rating, product.reviewCount)
    }

    /** A row of round swatches, one of them chosen: radio buttons that look like the colour. */
    private fun setUpColors(binding: ViewsShopDetailsBinding) {
        val group = binding.shp07Colors
        val context = group.context
        val inflater = LayoutInflater.from(context)
        product.colors.forEachIndexed { index, color ->
            val swatch = inflater.inflate(R.layout.views_shop_details_color, group, false) as RadioButton
            swatch.id = COLOR_IDS.getOrNull(index) ?: View.generateViewId()
            swatch.contentDescription = color.name
            // The colour, with a thin line around it so a pale one shows on the page, inside
            // the ring that marks the chosen one.
            val fill = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(color.swatch.toArgb())
                setStroke(context.dp(1), context.themeColor(MaterialR.attr.colorOutlineVariant))
            }
            val ring = AppCompatResources.getDrawable(context, R.drawable.views_shop_details_swatch_ring)
            val layers = LayerDrawable(arrayOf(ring, fill))
            val gap = context.dp(4)
            layers.setLayerInset(1, gap, gap, gap, gap)
            val press = ColorStateList.valueOf(context.themeColor(androidx.appcompat.R.attr.colorControlHighlight))
            val round = GradientDrawable().apply { shape = GradientDrawable.OVAL }
            swatch.background = RippleDrawable(press, layers, round)
            group.addView(
                swatch,
                (swatch.layoutParams as ViewGroup.MarginLayoutParams).apply {
                    marginStart = if (index == 0) 0 else context.dp(12)
                },
            )
        }
        group.check(group.getChildAt(colorIndex).id)
        showColorName(binding)
        group.setOnCheckedChangeListener { _, id ->
            val index = group.children.indexOfFirst { it.id == id }
            if (index < 0) return@setOnCheckedChangeListener
            colorIndex = index
            showColorName(binding)
        }
    }

    private fun showColorName(binding: ViewsShopDetailsBinding) {
        binding.shp07ColorName.text = "Colour: " + product.colors[colorIndex].name
    }

    /** One chip for each size, at most one of them chosen, and the way to the size guide. */
    private fun setUpSizes(binding: ViewsShopDetailsBinding) {
        val group = binding.shp07Sizes
        val inflater = LayoutInflater.from(group.context)
        product.sizes.forEach { option ->
            val chip = inflater.inflate(R.layout.views_shop_details_size, group, false) as Chip
            chip.id = SIZE_IDS[option] ?: View.generateViewId()
            chip.text = option
            chip.isChecked = option == size
            group.addView(chip)
        }
        group.setOnCheckedStateChangeListener { _, ids ->
            val chosen = group.children.firstOrNull { it.id == ids.firstOrNull() } as? Chip
            size = chosen?.text?.toString()
        }
        binding.shp07SizeGuideOpen.setOnClickListener {
            if (childFragmentManager.findFragmentByTag(SIZE_GUIDE_TAG) == null) {
                SizeGuideDialogFragment().show(childFragmentManager, SIZE_GUIDE_TAG)
            }
        }
    }

    private fun setUpQuantity(binding: ViewsShopDetailsBinding) {
        binding.shp07Quantity.quantity = quantity
        showTotal(binding)
        binding.shp07Quantity.onChange = { value ->
            quantity = value
            binding.shp07Quantity.quantity = value
            showTotal(binding)
        }
    }

    private fun showTotal(binding: ViewsShopDetailsBinding) {
        binding.shp07Total.text = formatPrice(product.price * quantity)
    }

    /** ANI-05: three lines, then the whole text; the height animates. */
    private fun setUpDescription(binding: ViewsShopDetailsBinding) {
        binding.shp07Description.text = product.description + DETAILS_AND_CARE
        showDescription(binding)
        binding.shp07DescriptionToggle.setOnClickListener {
            descriptionExpanded = !descriptionExpanded
            TransitionManager.beginDelayedTransition(binding.shp07Content, ChangeBounds())
            showDescription(binding)
        }
    }

    private fun showDescription(binding: ViewsShopDetailsBinding) {
        binding.shp07Description.maxLines = if (descriptionExpanded) Int.MAX_VALUE else DESCRIPTION_LINES
        binding.shp07DescriptionToggle.text = if (descriptionExpanded) "Show less" else "Read more"
    }

    private fun showReviews(binding: ViewsShopDetailsBinding) {
        val list = binding.shp07Reviews
        val inflater = LayoutInflater.from(list.context)
        ShopData.reviews.forEach { review ->
            val row = ViewsShopDetailsReviewBinding.inflate(inflater, list, true)
            row.shp07ReviewAvatar.loadImage(DemoImages.url(review.avatarSlot))
            row.shp07ReviewAuthor.text = review.author
            row.shp07ReviewDate.text = review.date
            row.shp07ReviewStars.rating = review.rating.toFloat()
            row.shp07ReviewStars.contentDescription = "${review.rating} of 5 stars"
            row.shp07ReviewTitle.text = review.title
            row.shp07ReviewBody.text = review.body
        }
    }

    /** A row of six other products, those of the same category first. */
    private fun setUpRelated(binding: ViewsShopDetailsBinding) {
        val related = ShopData.products
            .filter { it.number != product.number }
            .sortedByDescending { it.categoryId == product.categoryId }
            .take(RELATED_COUNT)
        binding.shp07Related.adapter = RelatedAdapter(related, store) { item ->
            navigator.open(ShopScreen.Details(item.number, RELATED_FROM))
        }
    }

    private fun addToBag() {
        val chosenSize = size
        if (chosenSize == null) {
            showSnackbar("Choose a size first.", SHORT_MILLIS)
            return
        }
        val added = quantity
        val lineId = store.addToBag(product.number, product.colors[colorIndex].name, chosenSize, added)
        Recording.event("add-to-bag", mapOf("productNumber" to product.number, "quantity" to added))
        showSnackbar("Added $added × ${product.name} ($chosenSize) to your bag.", LONG_MILLIS)
            ?.setAction("Undo") { store.takeFromBag(lineId, added) }
    }

    /** Shows [message] above the bottom bar, in place of the snackbar that is up. */
    private fun showSnackbar(message: String, millis: Int): Snackbar? {
        val binding = binding ?: return null
        snackbar?.dismiss()
        return Snackbar.make(binding.root, message, millis)
            .setAnchorView(binding.shp07BottomBar)
            .also {
                snackbar = it
                it.show()
            }
    }

    /** The cards of the "You may also like" row: the shop's product card, 150 dp wide. */
    private class RelatedAdapter(
        private val products: List<Product>,
        private val store: ShopStore,
        private val onOpen: (Product) -> Unit,
    ) : RecyclerView.Adapter<RelatedAdapter.Holder>() {

        class Holder(val card: ViewsShopProductCardBinding) : RecyclerView.ViewHolder(card.root)

        override fun getItemCount(): Int = products.size

        override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
            val card = ViewsShopProductCardBinding.inflate(LayoutInflater.from(parent.context), parent, false)
            card.root.updateLayoutParams { width = parent.context.dp(RELATED_WIDTH) }
            return Holder(card)
        }

        override fun onBindViewHolder(holder: Holder, position: Int) {
            val product = products[position]
            holder.card.root.updateLayoutParams<ViewGroup.MarginLayoutParams> {
                marginStart = if (position == 0) 0 else holder.card.root.context.dp(12)
            }
            ShopViews.bindProductCard(holder.card, product, store) { onOpen(product) }
        }
    }

    private companion object {
        const val STATE_COLOR = "details.color"
        const val STATE_SIZE = "details.size"
        const val STATE_QUANTITY = "details.quantity"
        const val STATE_DESCRIPTION = "details.description"

        const val SIZE_GUIDE_TAG = "size-guide"
        const val RELATED_FROM = "details-related"
        const val RELATED_COUNT = 6
        const val RELATED_WIDTH = 150
        const val DESCRIPTION_LINES = 3

        const val DOT_SIZE = 8
        const val DOT_SELECTED_WIDTH = 22
        const val DOT_MILLIS = 150L
        const val BADGE_INSET_X = 24
        const val BADGE_INSET_Y = 18

        // How long the Compose shop keeps a snackbar up: without and with an action.
        const val SHORT_MILLIS = 4_000
        const val LONG_MILLIS = 10_000

        /** Shown under every product description. The same for all products (fake data). */
        const val DETAILS_AND_CARE = "\n\nDetails and care\n" +
            "• Our model is 177 cm tall and wears size S\n" +
            "• Machine wash cold on a gentle cycle\n" +
            "• Do not tumble dry\n" +
            "• Iron on low heat, inside out\n" +
            "• Free returns within 30 days"

        /** The swatches' IDs, by position: shp_07_color_0 is SHP-07-color-0 in the Compose shop. */
        val COLOR_IDS = listOf(R.id.shp_07_color_0, R.id.shp_07_color_1, R.id.shp_07_color_2, R.id.shp_07_color_3)

        /** The size chips' IDs: shp_07_size_xs is SHP-07-size-XS in the Compose shop. */
        val SIZE_IDS = mapOf(
            "XS" to R.id.shp_07_size_xs,
            "S" to R.id.shp_07_size_s,
            "M" to R.id.shp_07_size_m,
            "L" to R.id.shp_07_size_l,
            "XL" to R.id.shp_07_size_xl,
            "36" to R.id.shp_07_size_36,
            "37" to R.id.shp_07_size_37,
            "38" to R.id.shp_07_size_38,
            "39" to R.id.shp_07_size_39,
            "40" to R.id.shp_07_size_40,
            "41" to R.id.shp_07_size_41,
            "One size" to R.id.shp_07_size_one_size,
        )
    }
}
