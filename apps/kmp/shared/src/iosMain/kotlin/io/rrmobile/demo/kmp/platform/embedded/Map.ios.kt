package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.viewinterop.UIKitView
import kotlinx.cinterop.ExperimentalForeignApi
import platform.CoreLocation.CLLocationCoordinate2DMake
import platform.MapKit.MKAnnotationView
import platform.MapKit.MKCoordinateRegionMakeWithDistance
import platform.MapKit.MKMapView
import platform.MapKit.MKMapViewDelegateProtocol
import platform.MapKit.MKPointAnnotation
import platform.UIKit.UIEdgeInsetsMake
import platform.darwin.NSObject

/** Apple Maps needs no key. */
@Composable
actual fun mapSupport(): MapSupport = MapSupport.Shown

// How much ground the map shows, in meters: about what Google Maps shows on a phone at zoom 12,
// and at zoom 14 for one chosen pin.
private const val ALL_PINS_SPAN = 12_000.0
private const val ONE_PIN_SPAN = 3_000.0

@OptIn(ExperimentalForeignApi::class)
@Composable
actual fun PlatformMap(
    pins: List<MapPin>,
    modifier: Modifier,
    selectedId: String?,
    bottomPadding: Dp,
    onSelect: (String) -> Unit,
) {
    val select = rememberUpdatedState(onSelect)
    // The map does not hold on to its delegate, so it is kept here.
    val taps = remember { PinTaps { select.value(it) } }
    val shown = remember { ShownPin() }
    UIKitView(
        factory = {
            MKMapView().apply {
                delegate = taps
                pins.forEach { pin ->
                    addAnnotation(
                        PinAnnotation(pin.id).apply {
                            setCoordinate(CLLocationCoordinate2DMake(pin.latitude, pin.longitude))
                            setTitle(pin.title)
                            setSubtitle(pin.snippet)
                        },
                    )
                }
                val center = CLLocationCoordinate2DMake(pins.map { it.latitude }.average(), pins.map { it.longitude }.average())
                setRegion(MKCoordinateRegionMakeWithDistance(center, ALL_PINS_SPAN, ALL_PINS_SPAN), animated = false)
            }
        },
        modifier = modifier,
        update = { map ->
            // The map keeps its middle, and Apple's own marks, clear of what covers its bottom.
            map.setLayoutMargins(UIEdgeInsetsMake(0.0, 0.0, bottomPadding.value.toDouble(), 0.0))
            val pin = pins.firstOrNull { it.id == selectedId }
            if (pin != null && shown.id != pin.id) {
                val center = CLLocationCoordinate2DMake(pin.latitude, pin.longitude)
                map.setRegion(MKCoordinateRegionMakeWithDistance(center, ONE_PIN_SPAN, ONE_PIN_SPAN), animated = true)
            }
            shown.id = pin?.id
        },
        onRelease = { it.delegate = null },
    )
}

/** The pin the map last moved to, so an update for another reason does not move it again. */
private class ShownPin(var id: String? = null)

private class PinAnnotation(val id: String) : MKPointAnnotation()

private class PinTaps(private val onSelect: (String) -> Unit) : NSObject(), MKMapViewDelegateProtocol {
    override fun mapView(mapView: MKMapView, didSelectAnnotationView: MKAnnotationView) {
        (didSelectAnnotationView.annotation as? PinAnnotation)?.let { onSelect(it.id) }
    }
}
