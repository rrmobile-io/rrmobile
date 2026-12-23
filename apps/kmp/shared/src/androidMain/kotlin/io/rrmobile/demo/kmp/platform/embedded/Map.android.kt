package io.rrmobile.demo.kmp.platform.embedded

import android.content.Context
import android.content.pm.PackageManager
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.Dp
import com.google.android.gms.maps.CameraUpdateFactory
import com.google.android.gms.maps.model.CameraPosition
import com.google.android.gms.maps.model.LatLng
import com.google.maps.android.compose.GoogleMap
import com.google.maps.android.compose.Marker
import com.google.maps.android.compose.rememberCameraPositionState
import com.google.maps.android.compose.rememberUpdatedMarkerState

/** Where the Maps SDK looks for its key in the app's manifest. */
private const val MAPS_KEY_NAME = "com.google.android.geo.API_KEY"

@Composable
actual fun mapSupport(): MapSupport {
    val context = LocalContext.current
    return remember(context) { if (hasMapsKey(context)) MapSupport.Shown else MapSupport.NoKey }
}

/**
 * True when the app's manifest carries a Google Maps key. The app module fills it from
 * MAPS_API_KEY in local.properties, and leaves it empty when there is none. This module reads the
 * manifest and not a build flag, because the key belongs to the app, not to the library.
 */
private fun hasMapsKey(context: Context): Boolean {
    val info = try {
        context.packageManager.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
    } catch (_: PackageManager.NameNotFoundException) {
        return false
    }
    return !info.metaData?.getString(MAPS_KEY_NAME).isNullOrBlank()
}

@Composable
actual fun PlatformMap(
    pins: List<MapPin>,
    modifier: Modifier,
    selectedId: String?,
    bottomPadding: Dp,
    onSelect: (String) -> Unit,
) {
    val center = LatLng(pins.map { it.latitude }.average(), pins.map { it.longitude }.average())
    val cameraPositionState = rememberCameraPositionState {
        position = CameraPosition.fromLatLngZoom(center, 12f)
    }
    LaunchedEffect(selectedId) {
        val pin = pins.firstOrNull { it.id == selectedId } ?: return@LaunchedEffect
        cameraPositionState.animate(CameraUpdateFactory.newLatLngZoom(LatLng(pin.latitude, pin.longitude), 14f))
    }
    GoogleMap(
        cameraPositionState = cameraPositionState,
        contentPadding = PaddingValues(bottom = bottomPadding),
        modifier = modifier,
    ) {
        pins.forEach { pin ->
            Marker(
                state = rememberUpdatedMarkerState(position = LatLng(pin.latitude, pin.longitude)),
                title = pin.title,
                snippet = pin.snippet,
                onClick = {
                    onSelect(pin.id)
                    false
                },
            )
        }
    }
}
