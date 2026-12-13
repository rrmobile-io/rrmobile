package com.example.rrmobile.compose.catalog.unstructured

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.os.Bundle
import android.view.View
import android.widget.Button
import android.widget.TextView
import androidx.fragment.app.Fragment
import com.example.rrmobile.compose.R

/**
 * A custom View for catalog row PLC-01. It draws five circles on its own Canvas; a tap moves
 * their colors one place along.
 */
class CirclesView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var shift = 0

    /** The colors of the circles, as ARGB integers. */
    var colors: IntArray = intArrayOf(0xFF3F51B5.toInt())
        set(value) {
            if (!value.contentEquals(field)) {
                field = value
                invalidate()
            }
        }

    init {
        contentDescription = "Five circles drawn by a custom View"
        setOnClickListener {
            shift += 1
            invalidate()
        }
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val count = 5
        val step = width / count.toFloat()
        val radius = minOf(step, height.toFloat()) * 0.4f
        for (index in 0 until count) {
            paint.color = colors[(index + shift) % colors.size]
            canvas.drawCircle(step * index + step / 2, height / 2f, radius, paint)
        }
    }
}

/**
 * A fragment for catalog row PLC-02, shown with AndroidFragment. Its view is an XML layout with a
 * TextView and a Button; the count it keeps survives a rotation.
 */
class CounterFragment : Fragment(R.layout.plc_fragment_counter) {
    private var count = 0
    private var textColor: Int? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        count = savedInstanceState?.getInt(KEY_COUNT) ?: 0
    }

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)
        val label = view.findViewById<TextView>(R.id.label)
        textColor?.let(label::setTextColor)
        show(label)
        view.findViewById<Button>(R.id.add).setOnClickListener {
            count += 1
            show(label)
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(KEY_COUNT, count)
    }

    /** Sets the label's color, so the text follows the app's theme rather than the window's. */
    fun setTextColor(color: Int) {
        textColor = color
        view?.findViewById<TextView>(R.id.label)?.setTextColor(color)
    }

    private fun show(label: TextView) {
        label.text = if (count == 0) "A fragment. Nothing added yet" else "A fragment. Added $count"
    }

    private companion object {
        const val KEY_COUNT = "count"
    }
}
