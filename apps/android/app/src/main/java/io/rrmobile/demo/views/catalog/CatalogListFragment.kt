package io.rrmobile.demo.views.catalog

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatalogListBinding
import io.rrmobile.demo.databinding.ViewsCatalogSectionItemBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar

/** The list of catalog sections: a RecyclerView with one row per section. */
class CatalogListFragment : Fragment(R.layout.views_catalog_list) {

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatalogListBinding.bind(view)
        val navigator = requireActivity() as CatalogNavigator
        setUpTopBar(binding.topBar, "Catalog", onBack = navigator::back)
        applyWindowInsets(view, top = binding.topBar.root, bottom = binding.catalog)
        binding.catalog.layoutManager = LinearLayoutManager(requireContext())
        binding.catalog.adapter = SectionsAdapter { section -> navigator.open(section.create()) }
    }

    override fun onResume() {
        super.onResume()
        Recording.screen("views/catalog", ViewsCatalogActivity.OWNER)
    }

    private class SectionsAdapter(
        private val onOpen: (ViewsCatalogSection) -> Unit,
    ) : RecyclerView.Adapter<SectionsAdapter.Holder>() {

        class Holder(val binding: ViewsCatalogSectionItemBinding) : RecyclerView.ViewHolder(binding.root)

        override fun getItemCount(): Int = ViewsCatalogSections.size

        override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
            Holder(ViewsCatalogSectionItemBinding.inflate(LayoutInflater.from(parent.context), parent, false))

        override fun onBindViewHolder(holder: Holder, position: Int) {
            val section = ViewsCatalogSections[position]
            holder.binding.catalogSectionCode.text = section.code
            holder.binding.catalogSectionTitle.text = section.title
            holder.binding.catalogSectionCount.text = "${section.elements} elements"
            holder.binding.root.setOnClickListener { onOpen(section) }
        }
    }
}
