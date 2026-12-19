package io.rrmobile.demo.views.shop.stores

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.core.view.isVisible
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import androidx.recyclerview.widget.SimpleItemAnimator
import com.google.android.gms.maps.CameraUpdateFactory
import com.google.android.gms.maps.GoogleMap
import com.google.android.gms.maps.MapView
import com.google.android.gms.maps.model.LatLng
import com.google.android.gms.maps.model.MarkerOptions
import com.google.android.material.snackbar.Snackbar
import io.rrmobile.demo.BuildConfig
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopStoresBinding
import io.rrmobile.demo.databinding.ViewsShopStoresRowBinding
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.shop.data.Store
import io.rrmobile.demo.views.shop.ShopArgs
import io.rrmobile.demo.views.shop.ShopFragment
import io.rrmobile.demo.views.ui.applyWindowInsets
import io.rrmobile.demo.views.ui.setUpTopBar
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * SHP-11: store locator. A map with a pin per store (PLC-04), which a recorder must show as a
 * placeholder, under a bottom sheet (OVL-07) that peeks with the list of stores (SRF-03). Each
 * store has a directions button. Without a Google Maps key a notice stands in for the map. When
 * the checkout asked for a pick-up store ([ShopArgs.CHOOSING]), the chosen row can be picked.
 */
class StoreLocatorFragment : ShopFragment(R.layout.views_shop_stores) {

    override val screenName: String get() = "store-locator"

    private val stores: List<Store> get() = ShopAccount.stores

    /** The store whose row or pin was pressed last. */
    private var selectedId: String? = null

    private var binding: ViewsShopStoresBinding? = null
    private var mapView: MapView? = null
    private var map: GoogleMap? = null

    /** What the map saved the last time it went away: where its camera was. */
    private var mapState: Bundle? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        selectedId = savedInstanceState?.getString(STATE_SELECTED)
        mapState = savedInstanceState?.getBundle(STATE_MAP)
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopStoresBinding.bind(view)
        this.binding = binding
        val choosing = arguments?.getBoolean(ShopArgs.CHOOSING) == true
        setUpTopBar(binding.topBar, if (choosing) "Choose a store" else "Stores", onBack = navigator::back)
        // The sheet ends above the navigation bar once it is pulled up.
        applyWindowInsets(view, top = binding.topBar.root, bottom = binding.shp11Sheet)

        binding.shp11Count.text = "${stores.size} stores near you"
        binding.shp11OpenNow.text = "${stores.count { it.openNow }} open now"
        binding.shp11List.layoutManager = LinearLayoutManager(requireContext())
        // A row that is chosen changes in place, without fading out and in.
        (binding.shp11List.itemAnimator as? SimpleItemAnimator)?.supportsChangeAnimations = false
        binding.shp11List.adapter = StoresAdapter(
            choosing = choosing,
            onSelect = ::select,
            onDirections = ::directions,
            onChoose = { chosen ->
                store.setPickUpStore(chosen.id)
                navigator.back()
            },
        ).also { it.submitList(rows()) }

        if (BuildConfig.HAS_MAPS_KEY) {
            setUpMap(binding.storesMapStub.inflate() as MapView)
        } else {
            binding.storesNoMapKeyStub.inflate()
        }
    }

    override fun onDestroyView() {
        binding = null
        super.onDestroyView()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(STATE_SELECTED, selectedId)
        // Without its view the fragment still has what the map saved when the view went.
        outState.putBundle(STATE_MAP, mapView?.let(::stateOf) ?: mapState)
    }

    override fun onLowMemory() {
        super.onLowMemory()
        mapView?.onLowMemory()
    }

    /**
     * Starts the map and keeps it in step with this screen: a MapView has to be told when the
     * screen starts, stops and goes away. It gets a bundle of its own for its saved state.
     */
    private fun setUpMap(mapView: MapView) {
        this.mapView = mapView
        val restored = mapState
        mapView.onCreate(restored)
        viewLifecycleOwner.lifecycle.addObserver(object : DefaultLifecycleObserver {
            override fun onStart(owner: LifecycleOwner) = mapView.onStart()
            override fun onResume(owner: LifecycleOwner) = mapView.onResume()
            override fun onPause(owner: LifecycleOwner) = mapView.onPause()
            override fun onStop(owner: LifecycleOwner) = mapView.onStop()
            override fun onDestroy(owner: LifecycleOwner) {
                mapState = stateOf(mapView)
                mapView.onDestroy()
                this@StoreLocatorFragment.mapView = null
                map = null
            }
        })
        mapView.getMapAsync { map ->
            this.map = map
            map.uiSettings.isZoomControlsEnabled = true
            // The controls and the logo keep clear of the sheet.
            map.setPadding(0, 0, 0, resources.getDimensionPixelSize(R.dimen.views_shop_stores_sheet_peek))
            stores.forEach { store ->
                map.addMarker(MarkerOptions().position(store.position).title(store.name).snippet(store.street))
                    ?.tag = store.id
            }
            // A map that comes back has its camera where it was. A new one shows all the stores.
            if (restored == null) {
                val center = LatLng(stores.map { it.latitude }.average(), stores.map { it.longitude }.average())
                map.moveCamera(CameraUpdateFactory.newLatLngZoom(center, OVERVIEW_ZOOM))
            }
            map.setOnMarkerClickListener { marker ->
                (marker.tag as? String)?.let(::select)
                // Not consumed: the map still centers the pin and opens its label.
                false
            }
        }
    }

    private fun stateOf(mapView: MapView): Bundle = Bundle().also(mapView::onSaveInstanceState)

    /** Marks a store in the list and moves the map to it. */
    private fun select(storeId: String) {
        if (storeId == selectedId) return
        selectedId = storeId
        (binding?.shp11List?.adapter as? StoresAdapter)?.submitList(rows())
        val store = stores.firstOrNull { it.id == storeId } ?: return
        map?.animateCamera(CameraUpdateFactory.newLatLngZoom(store.position, STORE_ZOOM))
    }

    private fun rows(): List<StoreRow> = stores.map { StoreRow(it, selected = it.id == selectedId) }

    /** Opens the phone's maps app. A demo store has a real-looking point but an invented street. */
    private fun directions(store: Store) {
        val point = "${store.latitude},${store.longitude}"
        val uri = Uri.parse("geo:$point?q=$point(${Uri.encode(store.name)})")
        try {
            startActivity(Intent(Intent.ACTION_VIEW, uri))
        } catch (_: ActivityNotFoundException) {
            val content = binding?.storesContent ?: return
            Snackbar.make(content, "No maps app on this phone.", Snackbar.LENGTH_SHORT).show()
        }
    }

    /** A store and whether it is the chosen one. */
    private data class StoreRow(val store: Store, val selected: Boolean)

    private class StoresAdapter(
        private val choosing: Boolean,
        private val onSelect: (String) -> Unit,
        private val onDirections: (Store) -> Unit,
        private val onChoose: (Store) -> Unit,
    ) : ListAdapter<StoreRow, StoresAdapter.Holder>(RowDiff) {

        class Holder(val binding: ViewsShopStoresRowBinding) : RecyclerView.ViewHolder(binding.root)

        override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
            Holder(ViewsShopStoresRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

        override fun onBindViewHolder(holder: Holder, position: Int) {
            val row = getItem(position)
            val store = row.store
            val binding = holder.binding
            val context = binding.root.context
            binding.shp11Store.isActivated = row.selected
            binding.shp11Store.setOnClickListener { onSelect(store.id) }
            binding.shp11StoreHours.text = (if (store.openNow) "Open now" else "Closed") + " · " + store.hours
            binding.shp11StoreHours.setTextColor(
                context.themeColor(if (store.openNow) MaterialR.attr.colorOnSurface else androidx.appcompat.R.attr.colorError),
            )
            binding.shp11StoreName.text = store.name
            binding.shp11StoreAddress.text = "${store.street} · ${store.distance}"
            binding.shp11Directions.contentDescription = "Directions to ${store.name}"
            binding.shp11Directions.setOnClickListener { onDirections(store) }
            binding.shp11Choose.isVisible = choosing && row.selected
            binding.shp11Choose.isEnabled = store.openNow
            binding.shp11Choose.text =
                if (store.openNow) "Pick up at ${store.name}" else "Closed today, choose another store"
            binding.shp11Choose.setOnClickListener { onChoose(store) }
        }
    }

    private object RowDiff : DiffUtil.ItemCallback<StoreRow>() {
        override fun areItemsTheSame(oldItem: StoreRow, newItem: StoreRow): Boolean = oldItem.store.id == newItem.store.id
        override fun areContentsTheSame(oldItem: StoreRow, newItem: StoreRow): Boolean = oldItem == newItem
    }

    private companion object {
        const val STATE_SELECTED = "selected"
        const val STATE_MAP = "map"

        /** Far enough out to show every store, and close enough to read one store's streets. */
        const val OVERVIEW_ZOOM = 12f
        const val STORE_ZOOM = 14f

        val Store.position: LatLng get() = LatLng(latitude, longitude)
    }
}
