package com.example.rrmobile.compose.shop.stores

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.BottomSheetScaffold
import androidx.compose.material3.Button
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SheetValue
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.rememberBottomSheetScaffoldState
import androidx.compose.material3.rememberBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.BuildConfig
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.shop.data.ShopAccount
import com.example.rrmobile.compose.shop.data.Store
import com.google.android.gms.maps.CameraUpdateFactory
import com.google.android.gms.maps.model.CameraPosition
import com.google.android.gms.maps.model.LatLng
import com.google.maps.android.compose.GoogleMap
import com.google.maps.android.compose.Marker
import com.google.maps.android.compose.rememberCameraPositionState
import com.google.maps.android.compose.rememberUpdatedMarkerState
import kotlinx.coroutines.launch

private val SheetPeek = 240.dp

/**
 * SHP-11: store locator. A map with a pin per store (PLC-04), which a recorder must show as a
 * placeholder, under a bottom sheet scaffold (OVL-07) that peeks with the list of stores (SRF-03).
 * Each store has a directions button. Without a Google Maps key (decision 17) a notice stands in
 * for the map. With [choosing], the checkout asked for a pick-up store and each row can be chosen.
 */
@Composable
fun StoreLocatorScreen(
    choosing: Boolean,
    onBack: () -> Unit,
    onChosen: (String) -> Unit,
    onOpenSettings: () -> Unit,
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val snackbarHostState = remember { SnackbarHostState() }
    val scaffoldState = rememberBottomSheetScaffoldState(
        bottomSheetState = rememberBottomSheetState(
            initialValue = SheetValue.PartiallyExpanded,
            enabledValues = setOf(SheetValue.PartiallyExpanded, SheetValue.Expanded),
        ),
    )
    var selectedId by rememberSaveable { mutableStateOf<String?>(null) }
    val stores = ShopAccount.stores

    // Opens the phone's maps app. A demo store has a real-looking point but an invented street.
    val directions: (Store) -> Unit = { store ->
        val uri = Uri.parse("geo:${store.latitude},${store.longitude}?q=${store.latitude},${store.longitude}(${Uri.encode(store.name)})")
        try {
            context.startActivity(Intent(Intent.ACTION_VIEW, uri))
        } catch (_: ActivityNotFoundException) {
            scope.launch { snackbarHostState.showSnackbar("No maps app on this phone.") }
        }
    }

    BottomSheetScaffold(
        scaffoldState = scaffoldState,
        sheetPeekHeight = SheetPeek,
        topBar = {
            TopAppBar(
                title = { Text(text = if (choosing) "Choose a store" else "Stores") },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(painter = painterResource(R.drawable.ic_arrow_back), contentDescription = "Back")
                    }
                },
                actions = {
                    IconButton(onClick = onOpenSettings) {
                        Icon(painter = painterResource(R.drawable.ic_tune), contentDescription = "Settings and SDK panel")
                    }
                },
            )
        },
        snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
        sheetContent = {
            StoreList(
                stores = stores,
                selectedId = selectedId,
                choosing = choosing,
                onSelect = { selectedId = it },
                onDirections = directions,
                onChoose = onChosen,
            )
        },
        modifier = Modifier.testTag("SHP-11-scaffold"),
    ) { padding ->
        Box(modifier = Modifier.padding(padding).fillMaxSize()) {
            if (BuildConfig.HAS_MAPS_KEY) {
                StoreMap(stores = stores, selectedId = selectedId, bottomPadding = SheetPeek, onSelect = { selectedId = it })
            } else {
                NoMapKeyNotice(bottomPadding = SheetPeek)
            }
        }
    }
}

/** PLC-04: Google Maps with a pin per store. Only shown when the build has a key. */
@Composable
private fun StoreMap(stores: List<Store>, selectedId: String?, bottomPadding: Dp, onSelect: (String) -> Unit) {
    val center = LatLng(stores.map { it.latitude }.average(), stores.map { it.longitude }.average())
    val cameraPositionState = rememberCameraPositionState {
        position = CameraPosition.fromLatLngZoom(center, 12f)
    }
    LaunchedEffect(selectedId) {
        val store = stores.firstOrNull { it.id == selectedId } ?: return@LaunchedEffect
        cameraPositionState.animate(CameraUpdateFactory.newLatLngZoom(LatLng(store.latitude, store.longitude), 14f))
    }
    GoogleMap(
        cameraPositionState = cameraPositionState,
        contentPadding = PaddingValues(bottom = bottomPadding),
        modifier = Modifier
            .fillMaxSize()
            .testTag("SHP-11-map"),
    ) {
        stores.forEach { store ->
            Marker(
                state = rememberUpdatedMarkerState(position = LatLng(store.latitude, store.longitude)),
                title = store.name,
                snippet = store.street,
                onClick = {
                    onSelect(store.id)
                    false
                },
            )
        }
    }
}

/** What stands in for the map when there is no key (decision 17). */
@Composable
private fun NoMapKeyNotice(bottomPadding: Dp) {
    Box(
        contentAlignment = Alignment.Center,
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.surfaceContainerHigh)
            .padding(bottom = bottomPadding)
            .testTag("SHP-11-no-map-key"),
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.padding(32.dp)) {
            Icon(
                painter = painterResource(R.drawable.ic_map),
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.size(48.dp),
            )
            Spacer(Modifier.height(12.dp))
            Text(text = "No map key", style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(4.dp))
            Text(
                text = "This build has no Google Maps key, so the map is not shown. " +
                    "Put MAPS_API_KEY in local.properties and build again to see it.",
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center,
            )
        }
    }
}

/** The sheet's content: a summary line, then one row per store (SRF-03). */
@Composable
private fun StoreList(
    stores: List<Store>,
    selectedId: String?,
    choosing: Boolean,
    onSelect: (String) -> Unit,
    onDirections: (Store) -> Unit,
    onChoose: (String) -> Unit,
) {
    Column(modifier = Modifier.navigationBarsPadding().testTag("SHP-11-sheet")) {
        Text(
            text = "${stores.size} stores near you",
            style = MaterialTheme.typography.titleLarge,
            modifier = Modifier.padding(horizontal = 16.dp),
        )
        Text(
            text = "${stores.count { it.openNow }} open now",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(horizontal = 16.dp),
        )
        Spacer(Modifier.height(8.dp))
        LazyColumn(modifier = Modifier.testTag("SHP-11-list")) {
            items(stores, key = { it.id }) { store ->
                val selected = store.id == selectedId
                ListItem(
                    selected = selected,
                    onClick = { onSelect(store.id) },
                    leadingContent = { Icon(painter = painterResource(R.drawable.ic_store), contentDescription = null) },
                    overlineContent = {
                        Text(
                            text = (if (store.openNow) "Open now" else "Closed") + " · " + store.hours,
                            color = if (store.openNow) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.error,
                        )
                    },
                    supportingContent = { Text(text = "${store.street} · ${store.distance}") },
                    trailingContent = {
                        FilledTonalIconButton(
                            onClick = { onDirections(store) },
                            modifier = Modifier.testTag("SHP-11-directions-${store.id}"),
                        ) {
                            Icon(painter = painterResource(R.drawable.ic_directions), contentDescription = "Directions to ${store.name}")
                        }
                    },
                    modifier = Modifier.testTag("SHP-11-store-${store.id}"),
                ) { Text(text = store.name) }
                if (choosing && selected) {
                    Button(
                        onClick = { onChoose(store.id) },
                        enabled = store.openNow,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp, vertical = 4.dp)
                            .testTag("SHP-11-choose-${store.id}"),
                    ) {
                        Text(text = if (store.openNow) "Pick up at ${store.name}" else "Closed today, choose another store")
                    }
                }
            }
            item { Spacer(Modifier.height(16.dp)) }
        }
    }
}
