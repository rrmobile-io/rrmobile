package io.rrmobile.demo.views.catalog.components

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.annotation.LayoutRes
import androidx.fragment.app.Fragment
import io.rrmobile.demo.databinding.ViewsCatalogSectionBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.catalog.CatalogNavigator
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar

/**
 * The frame of one catalog section: the top bar and one scrolling column of elements. The column
 * moves up with the keyboard, so a focused field is never hidden behind it. It is the twin of
 * SectionPage in the Compose catalog.
 *
 * A section passes its own layout as [content]: a vertical LinearLayout whose children are the
 * section's rows, each an [ElementView]. The rows are in the order of the elements list.
 *
 * @param title the title in the top bar, such as "Text input"
 * @param route the end of the screen name the recorder gets, such as "input"
 */
abstract class SectionFragment(
    private val title: String,
    private val route: String,
    @param:LayoutRes private val content: Int,
) : Fragment() {

    protected val navigator: CatalogNavigator get() = requireActivity() as CatalogNavigator

    final override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
        val binding = ViewsCatalogSectionBinding.inflate(inflater, container, false)
        inflater.inflate(content, binding.catalogSectionColumn, true)
        return binding.root
    }

    final override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatalogSectionBinding.bind(view)
        setUpTopBar(binding.topBar, title, onBack = navigator::back)
        applyWindowInsets(view, top = binding.topBar.root, bottom = binding.catalogSectionScroll)
        onSectionCreated(binding.catalogSectionColumn.getChildAt(0), savedInstanceState)
    }

    /**
     * The section's layout is on the screen. [content] is its root view, so
     * `ViewsCatXxxBinding.bind(content)` gives its views.
     */
    protected open fun onSectionCreated(content: View, savedInstanceState: Bundle?) = Unit

    override fun onResume() {
        super.onResume()
        Recording.screen("views/catalog/$route", ViewsCatalogActivity.OWNER)
    }
}
