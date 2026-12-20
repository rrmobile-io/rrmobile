package io.rrmobile.demo.views.shop.search

import android.content.res.ColorStateList
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import com.google.android.material.bottomsheet.BottomSheetDialog
import com.google.android.material.bottomsheet.BottomSheetDialogFragment
import com.google.android.material.chip.Chip
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopSearchFilterSheetBinding
import io.rrmobile.demo.databinding.ViewsShopSearchSizeChipBinding
import io.rrmobile.demo.databinding.ViewsShopSearchSwatchBinding
import io.rrmobile.demo.shop.data.ShopData

/**
 * OVL-06: the filters of the search, in a modal sheet that opens half way and drags to full
 * height: a price range slider (SEL-05), size chips (SEL-08), colour swatches and switches
 * (SEL-03). The filters change only when "Show" is pressed; closing the sheet any other way
 * drops the changes.
 */
internal class SearchFilterSheet : BottomSheetDialogFragment() {

    private var binding: ViewsShopSearchFilterSheetBinding? = null

    /** What the sheet shows now. The search gets it when "Show" is pressed. */
    private var draft = SearchFilters()

    private val query: String get() = requireArguments().getString(ARG_QUERY).orEmpty()

    /** Every size the shop sells. The size chips are in this order. */
    private val sizes = ShopData.products.flatMap { it.sizes }.distinct()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        draft = SearchFilters.fromBundle(savedInstanceState?.getBundle(STATE_DRAFT) ?: requireArguments().getBundle(ARG_FILTERS))
    }

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
        val binding = ViewsShopSearchFilterSheetBinding.inflate(inflater, container, false)
        this.binding = binding
        return binding.root
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = binding ?: return
        // Half the screen first; drag up for full height, down to close.
        (dialog as? BottomSheetDialog)?.behavior?.peekHeight = resources.displayMetrics.heightPixels / 2

        binding.shp06FilterReset.setOnClickListener {
            draft = SearchFilters()
            showChoices(binding)
        }
        binding.shp06FilterApply.setOnClickListener {
            parentFragmentManager.setFragmentResult(RESULT, draft.toBundle())
            dismiss()
        }

        binding.shp06Price.addOnChangeListener { slider, _, _ ->
            change { it.copy(minPrice = slider.values[0], maxPrice = slider.values[1]) }
        }

        val inflater = LayoutInflater.from(view.context)
        sizes.forEach { size ->
            val chip = ViewsShopSearchSizeChipBinding.inflate(inflater, binding.shp06Sizes, false).root
            chip.id = SIZE_IDS[size] ?: View.generateViewId()
            chip.text = size
            chip.setOnCheckedChangeListener { _, checked ->
                change { it.copy(sizes = if (checked) it.sizes + size else it.sizes - size) }
            }
            binding.shp06Sizes.addView(chip)
        }

        ColorGroup.entries.forEach { group ->
            val swatch = ViewsShopSearchSwatchBinding.inflate(inflater, binding.shp06Colors, true)
            swatch.shp06Swatch.id = group.viewId
            swatch.shp06Swatch.contentDescription = group.label
            swatch.shp06SwatchFill.backgroundTintList = ColorStateList.valueOf(view.context.getColor(group.swatch))
            swatch.shp06SwatchCheck.imageTintList = ColorStateList.valueOf(
                view.context.getColor(
                    if (group.isLight) R.color.views_shop_search_swatch_check_dark else R.color.views_shop_search_swatch_check_light,
                ),
            )
            swatch.shp06SwatchLabel.text = group.label
            swatch.shp06Swatch.setOnClickListener {
                change { it.copy(colors = if (group in it.colors) it.colors - group else it.colors + group) }
                showChoices(binding)
            }
        }

        binding.shp06Sale.setOnCheckedChangeListener { _, checked -> change { it.copy(onSaleOnly = checked) } }
        binding.shp06New.setOnCheckedChangeListener { _, checked -> change { it.copy(newOnly = checked) } }

        showChoices(binding)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBundle(STATE_DRAFT, draft.toBundle())
    }

    override fun onDestroyView() {
        binding = null
        super.onDestroyView()
    }

    private fun change(update: (SearchFilters) -> SearchFilters) {
        val next = update(draft)
        if (next == draft) return
        draft = next
        binding?.let(::showResult)
    }

    /** Puts every control where the draft says. The controls' listeners find nothing to change. */
    private fun showChoices(binding: ViewsShopSearchFilterSheetBinding) {
        val shown = draft
        binding.shp06Price.setValues(shown.minPrice, shown.maxPrice)
        sizes.forEachIndexed { index, size ->
            (binding.shp06Sizes.getChildAt(index) as Chip).isChecked = size in shown.sizes
        }
        ColorGroup.entries.forEach { group ->
            val swatch = binding.shp06Colors.findViewById<View>(group.viewId)
            val chosen = group in shown.colors
            swatch.isSelected = chosen
            swatch.findViewById<View>(R.id.shp_06_swatch_check).visibility = if (chosen) View.VISIBLE else View.INVISIBLE
        }
        binding.shp06Sale.isChecked = shown.onSaleOnly
        binding.shp06New.isChecked = shown.newOnly
        showResult(binding)
    }

    /** The price as text, and how many products the draft would find. */
    private fun showResult(binding: ViewsShopSearchFilterSheetBinding) {
        binding.shp06PriceLabel.text = priceRange(draft.minPrice.toInt(), draft.maxPrice.toInt())
        binding.shp06FilterApply.text = "Show ${searchResults(query, draft).size}"
    }

    companion object {
        /** The fragment result the sheet sends when "Show" is pressed: the filters as a bundle. */
        const val RESULT = "search-filters"

        private const val ARG_QUERY = "query"
        private const val ARG_FILTERS = "filters"
        private const val STATE_DRAFT = "draft"

        private val SIZE_IDS = mapOf(
            "XS" to R.id.shp_06_size_xs,
            "S" to R.id.shp_06_size_s,
            "M" to R.id.shp_06_size_m,
            "L" to R.id.shp_06_size_l,
            "XL" to R.id.shp_06_size_xl,
            "One size" to R.id.shp_06_size_one_size,
            "36" to R.id.shp_06_size_36,
            "37" to R.id.shp_06_size_37,
            "38" to R.id.shp_06_size_38,
            "39" to R.id.shp_06_size_39,
            "40" to R.id.shp_06_size_40,
            "41" to R.id.shp_06_size_41,
        )

        /** A sheet that starts from [filters] and counts the results of [query]. */
        fun newInstance(query: String, filters: SearchFilters): SearchFilterSheet = SearchFilterSheet().apply {
            arguments = Bundle().apply {
                putString(ARG_QUERY, query)
                putBundle(ARG_FILTERS, filters.toBundle())
            }
        }
    }
}
