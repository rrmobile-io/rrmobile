package io.rrmobile.demo.views.catalog.components

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.annotation.LayoutRes
import androidx.fragment.app.Fragment
import io.rrmobile.demo.databinding.ViewsCatalogDemoScreenBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.catalog.CatalogNavigator
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar

/**
 * The frame of a demo that has a screen of its own: the app's top bar and the demo below it, in
 * the whole window. A catalog row opens it with `navigator.open(...)` from its OpenDemoButton.
 * A demo that shows a top bar of its own extends Fragment instead and handles the window insets
 * itself.
 *
 * @param route the end of the screen name the recorder gets, such as "scrolling/long-list"
 */
abstract class DemoScreenFragment(
    private val title: String,
    private val route: String,
    @param:LayoutRes private val content: Int,
) : Fragment() {

    protected val navigator: CatalogNavigator get() = requireActivity() as CatalogNavigator

    final override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View {
        val binding = ViewsCatalogDemoScreenBinding.inflate(inflater, container, false)
        inflater.inflate(content, binding.catalogDemoContent, true)
        return binding.root
    }

    final override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatalogDemoScreenBinding.bind(view)
        setUpTopBar(binding.topBar, title, onBack = navigator::back)
        applyWindowInsets(view, top = binding.topBar.root, bottom = binding.catalogDemoContent)
        onDemoCreated(binding.catalogDemoContent.getChildAt(0), savedInstanceState)
    }

    /** The demo's layout is on the screen. [content] is its root view. */
    protected open fun onDemoCreated(content: View, savedInstanceState: Bundle?) = Unit

    override fun onResume() {
        super.onResume()
        Recording.screen("views/catalog/$route", ViewsCatalogActivity.OWNER)
    }
}
