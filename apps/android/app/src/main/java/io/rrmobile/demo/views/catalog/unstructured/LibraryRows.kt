package io.rrmobile.demo.views.catalog.unstructured

import android.content.Context
import android.os.Bundle
import android.widget.TextView
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import com.airbnb.lottie.LottieDrawable
import com.airbnb.lottie.LottieProperty
import com.airbnb.lottie.model.KeyPath
import com.airbnb.lottie.value.LottieValueCallback
import com.github.mikephil.charting.charts.Chart
import com.github.mikephil.charting.components.MarkerView
import com.github.mikephil.charting.components.XAxis
import com.github.mikephil.charting.data.BarData
import com.github.mikephil.charting.data.BarDataSet
import com.github.mikephil.charting.data.BarEntry
import com.github.mikephil.charting.data.Entry
import com.github.mikephil.charting.data.LineData
import com.github.mikephil.charting.data.LineDataSet
import com.github.mikephil.charting.data.PieData
import com.github.mikephil.charting.data.PieDataSet
import com.github.mikephil.charting.data.PieEntry
import com.github.mikephil.charting.formatter.DefaultValueFormatter
import com.github.mikephil.charting.formatter.IndexAxisValueFormatter
import com.github.mikephil.charting.highlight.Highlight
import com.github.mikephil.charting.listener.OnChartValueSelectedListener
import com.google.android.gms.maps.CameraUpdateFactory
import com.google.android.gms.maps.MapView
import com.google.android.gms.maps.model.LatLng
import com.google.android.gms.maps.model.MarkerOptions
import io.rrmobile.demo.BuildConfig
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatPlc04Binding
import io.rrmobile.demo.databinding.ViewsCatPlc07Binding
import io.rrmobile.demo.databinding.ViewsCatPlc08Binding
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.views.ui.themeColor
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

/**
 * PLC-04: the shop's three stores as pins on a MapView, which has to be told when the page
 * starts, stops and goes. Without a Google Maps key the notice the shop shows stands in for it.
 * [saved] is what the map saved when it went last; [onSave] gets what it saves when it goes.
 */
internal fun bindMap(binding: ViewsCatPlc04Binding, owner: LifecycleOwner, saved: Bundle?, onSave: (Bundle) -> Unit) {
    binding.plc04Frame.clipToOutline = true
    if (!BuildConfig.HAS_MAPS_KEY) {
        binding.plc04NoMapKeyStub.inflate()
        return
    }
    val map = binding.plc04MapStub.inflate() as MapView
    map.onCreate(saved)
    owner.lifecycle.addObserver(object : DefaultLifecycleObserver {
        override fun onStart(owner: LifecycleOwner) = map.onStart()
        override fun onResume(owner: LifecycleOwner) = map.onResume()
        override fun onPause(owner: LifecycleOwner) = map.onPause()
        override fun onStop(owner: LifecycleOwner) = map.onStop()
        override fun onDestroy(owner: LifecycleOwner) {
            onSave(Bundle().also(map::onSaveInstanceState))
            map.onDestroy()
        }
    })
    map.getMapAsync { google ->
        val stores = ShopAccount.stores
        stores.forEach { store ->
            google.addMarker(MarkerOptions().position(LatLng(store.latitude, store.longitude)).title(store.name).snippet(store.street))
        }
        // A map that comes back has its camera where it was.
        if (saved == null) {
            val center = LatLng(stores.map { it.latitude }.average(), stores.map { it.longitude }.average())
            google.moveCamera(CameraUpdateFactory.newLatLngZoom(center, 12f))
        }
    }
}

/**
 * PLC-07: the order confirmation in a LottieAnimationView, recolored from the theme. Before the
 * first play it rests on its last picture. The play button plays it once; the loop switch plays
 * it again and again, and when it is turned off the animation ends its round and stops.
 */
internal class LottieRow(private val binding: ViewsCatPlc07Binding, private val state: UnstructuredState) {

    private val animation = binding.plc07Animation

    init {
        val context = binding.root.context
        val accent = context.themeColor(androidx.appcompat.R.attr.colorPrimary)
        val onAccent = context.themeColor(MaterialR.attr.colorOnPrimary)
        animation.addValueCallback(KeyPath("circle", "**"), LottieProperty.COLOR, LottieValueCallback(accent))
        animation.addValueCallback(KeyPath("ring", "**"), LottieProperty.STROKE_COLOR, LottieValueCallback(accent))
        animation.addValueCallback(KeyPath("check", "**"), LottieProperty.STROKE_COLOR, LottieValueCallback(onAccent))
        animation.progress = 1f
        binding.plc07Play.setOnClickListener {
            state.lottiePlays++
            animation.repeatCount = 0
            animation.playAnimation()
            show()
        }
        binding.plc07Loop.setOnCheckedChangeListener { _, loop -> loop(loop) }
        show()
    }

    /** Loops the animation, or lets it end its round. */
    fun loop(on: Boolean) {
        binding.plc07Play.isEnabled = !on
        if (on) {
            animation.repeatCount = LottieDrawable.INFINITE
            if (!animation.isAnimating) animation.playAnimation()
        } else {
            animation.repeatCount = 0
        }
        show()
    }

    fun pause() = animation.pauseAnimation()

    fun resume() {
        if (binding.plc07Loop.isChecked) animation.resumeAnimation()
    }

    private fun show() {
        binding.plc07State.text = when {
            binding.plc07Loop.isChecked -> "Looping"
            state.lottiePlays == 0 -> "Not played yet: the last picture shows"
            state.lottiePlays == 1 -> "Played once"
            else -> "Played ${state.lottiePlays} times"
        }
    }
}

/**
 * PLC-08: the six numbers of the Compose row in a BarChart, a LineChart and a PieChart of
 * MPAndroidChart. A tap on a value shows a MarkerView over it and names it in a line. Dragging
 * and zooming are off, so the charts never fight the page's scrolling.
 */
internal class ChartsRow(private val binding: ViewsCatPlc08Binding, private val state: UnstructuredState) {

    private val context = binding.root.context
    private val text = context.themeColor(MaterialR.attr.colorOnSurfaceVariant)
    private val whole = DefaultValueFormatter(0)
    private val palette = listOf(
        androidx.appcompat.R.attr.colorPrimary,
        MaterialR.attr.colorTertiary,
        MaterialR.attr.colorSecondary,
        androidx.appcompat.R.attr.colorError,
        MaterialR.attr.colorOutline,
        MaterialR.attr.colorPrimaryContainer,
    ).map(context::themeColor)

    init {
        val selected = object : OnChartValueSelectedListener {
            override fun onValueSelected(e: Entry<*>, h: Highlight) {
                state.chartSelected = "Tapped: number ${e.x.roundToInt() + 1}, ${e.y.roundToInt()}"
                binding.plc08Selected.text = state.chartSelected
            }

            override fun onNothingSelected() = Unit
        }
        listOf(binding.plc08Bar, binding.plc08Line).forEach { chart ->
            setUp(chart)
            chart.xAxis.position = XAxis.XAxisPosition.BOTTOM
            chart.xAxis.granularity = 1f
            // The numbers are counted from 1, as in the line under the charts.
            chart.xAxis.valueFormatter = IndexAxisValueFormatter(List(6) { "${it + 1}" })
            chart.xAxis.isDrawGridLinesEnabled = false
            chart.xAxis.textColor = text
            chart.axisLeft.textColor = text
            chart.axisRight.isEnabled = false
            // The values start from zero, as on the Compose side, so the charts can be compared.
            chart.axisLeft.axisMinimum = 0f
            chart.isDragEnabled = false
            chart.isScaleEnabled = false
            chart.isDoubleTapToZoomEnabled = false
            chart.onChartValueSelectedListener = selected
        }
        setUp(binding.plc08Pie)
        binding.plc08Pie.isRotationEnabled = false
        binding.plc08Pie.holeColor = context.themeColor(android.R.attr.colorBackground)
        binding.plc08Pie.isDrawEntryLabelsEnabled = false
        binding.plc08Pie.setExtraOffsets(24f, 8f, 24f, 8f)
        binding.plc08Pie.onChartValueSelectedListener = selected
        binding.plc08Selected.text = state.chartSelected
        binding.plc08NewNumbers.setOnClickListener {
            state.chartRound++
            show()
        }
        show()
    }

    private fun setUp(chart: Chart<*>) {
        chart.description.isEnabled = false
        chart.legend.isEnabled = false
        chart.noDataTextColor = text
        chart.marker = NumberMarker(context).also { it.chartView = chart }
    }

    private fun show() {
        val values = List(6) { index -> (index * 37 + state.chartRound * 53) % 90 + 10 }
        val bars = values.mapIndexed { index, value -> BarEntry<Nothing>(index.toFloat(), value.toFloat(), data = null) }
        binding.plc08Bar.data = BarData(
            BarDataSet(bars, "Numbers").apply {
                color = palette[1]
                valueTextColor = text
                valueFormatter = whole
            },
        )
        val points = values.mapIndexed { index, value -> Entry<Nothing>(index.toFloat(), value.toFloat(), data = null) }
        binding.plc08Line.data = LineData(
            LineDataSet(points, "Numbers").apply {
                color = palette[0]
                circleColor = palette[0]
                lineWidth = 2f
                valueTextColor = text
                valueFormatter = whole
            },
        )
        val slices = values.mapIndexed { index, value -> PieEntry<Nothing>(value.toFloat(), "${index + 1}", data = null) }
        binding.plc08Pie.data = PieData(
            PieDataSet(slices, "Numbers").apply {
                setColors(*palette.toIntArray())
                // The values sit outside the slices, on lines, so they read on any slice color.
                yValuePosition = PieDataSet.ValuePosition.OUTSIDE_SLICE
                valueLineColor = text
                valueTextColor = text
                valueTextSize = 12f
                valueFormatter = whole
            },
        )
        listOf<Chart<*>>(binding.plc08Bar, binding.plc08Line, binding.plc08Pie).forEach {
            it.highlightValues(emptyList())
            it.notifyDataSetChanged()
            it.invalidate()
        }
    }

    /** The label a chart draws over the value that was tapped. */
    private class NumberMarker(context: Context) : MarkerView(context, R.layout.views_cat_plc_08_marker) {
        private val label: TextView = findViewById(R.id.plc_08_marker_text)

        override fun refreshContent(e: Entry<*>, highlight: Highlight) {
            label.text = "${e.y.roundToInt()}"
            super.refreshContent(e, highlight)
            setOffset(-(width / 2f), -height.toFloat())
        }
    }
}
