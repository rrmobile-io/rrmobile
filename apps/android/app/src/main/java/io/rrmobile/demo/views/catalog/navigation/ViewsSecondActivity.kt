package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import io.rrmobile.demo.R
import io.rrmobile.demo.views.ViewsBaseActivity

/** Catalog row NAV-21 of the Views side: a second activity, for a screen change between activities. Not built yet. */
class ViewsSecondActivity : ViewsBaseActivity() {
    override val screenOwner: String get() = "views-second"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.views_stub)
    }
}
