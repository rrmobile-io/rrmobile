package io.rrmobile.demo.views.catalog.scrolling

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatScrCollapsingBarBinding
import io.rrmobile.demo.databinding.ViewsCatScrCollapsingRowBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.ViewsBaseActivity
import io.rrmobile.demo.views.catalog.CatalogNavigator
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import io.rrmobile.demo.views.ui.applyWindowInsets

/**
 * SCR-07 on a screen of its own: nested scrolling. A drag on the list first collapses the large
 * top bar (Material's AppBarLayout in a CoordinatorLayout), then shrinks the banner (a
 * [BannerScrollLayout], written here), and only then moves the list.
 */
class CollapsingBarFragment : Fragment(R.layout.views_cat_scr_collapsing_bar) {

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatScrCollapsingBarBinding.bind(view)

        // The bar is this screen's own, so it sets up what the app's top bar would.
        binding.scr07Toolbar.setNavigationOnClickListener { (requireActivity() as CatalogNavigator).back() }
        binding.scr07Toolbar.setOnMenuItemClickListener { item ->
            if (item.itemId == R.id.views_action_settings) {
                (requireActivity() as ViewsBaseActivity).openSettings()
                true
            } else {
                false
            }
        }

        binding.scr07List.adapter = RowsAdapter()
        applyWindowInsets(view, top = binding.scr07Bar, bottom = binding.scr07List)
    }

    override fun onResume() {
        super.onResume()
        Recording.screen("views/catalog/scrolling/collapsing-bar", ViewsCatalogActivity.OWNER)
    }

    private class RowsAdapter : RecyclerView.Adapter<RowsAdapter.Holder>() {

        class Holder(val binding: ViewsCatScrCollapsingRowBinding) : RecyclerView.ViewHolder(binding.root)

        override fun getItemCount(): Int = 60

        override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
            Holder(ViewsCatScrCollapsingRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

        override fun onBindViewHolder(holder: Holder, position: Int) {
            holder.binding.scr07RowTitle.text = "Row ${position + 1}"
        }
    }
}
