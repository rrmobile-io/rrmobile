package io.rrmobile.demo.views.shop.search

import androidx.lifecycle.LiveData
import androidx.lifecycle.MutableLiveData
import androidx.lifecycle.ViewModel
import io.rrmobile.demo.views.shop.ShopStore

/**
 * The recent searches the user took off the list in the search view. The shop's store keeps the
 * recent searches and can only add to them, so the ones to leave out are remembered here. It
 * lives as long as the store does: while the shop is open.
 */
internal class SearchHistory : ViewModel() {
    private val forgottenData = MutableLiveData<Set<String>>(emptySet())

    /** Recent searches that no longer show, as the store writes them: trimmed, in lowercase. */
    val forgotten: LiveData<Set<String>> get() = forgottenData

    /** The store's recent searches without the forgotten ones. */
    fun recent(store: ShopStore): List<String> =
        store.recentSearches.value.orEmpty() - forgottenData.value.orEmpty()

    fun forget(search: String) {
        forgottenData.value = forgottenData.value.orEmpty() + search
    }

    /** Records a search in the store. A forgotten search that is made again shows again. */
    fun record(store: ShopStore, query: String) {
        store.recordSearch(query)
        forgottenData.value = forgottenData.value.orEmpty() - query.trim().lowercase()
    }
}
