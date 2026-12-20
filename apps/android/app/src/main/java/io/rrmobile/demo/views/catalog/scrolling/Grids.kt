package io.rrmobile.demo.views.catalog.scrolling

import androidx.recyclerview.widget.GridLayoutManager
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatScrBinding
import io.rrmobile.demo.views.ui.dp

/** SCR-04 and SCR-05: grids. The layout managers and their span counts are in the layout. */
internal fun setUpGrids(binding: ViewsCatScrBinding) {
    // Three columns. Position 0 is the header, which takes the whole line; cell 4 takes two columns.
    val fixed = binding.scr04Fixed
    (fixed.layoutManager as GridLayoutManager).spanSizeLookup = object : GridLayoutManager.SpanSizeLookup() {
        override fun getSpanSize(position: Int): Int = when (position) {
            0 -> 3
            4 -> 2
            else -> 1
        }
    }
    fixed.adapter = BlocksAdapter(
        itemId = R.id.scr_04_cell,
        count = 41,
        height = { if (it == 0) 36 else 56 },
        tone = { if (it == 0) 3 else it - 1 },
        label = { if (it == 0) "Header: spans the whole line" else "$it" },
    )

    // As many columns as fit. A GridLayoutManager has no such mode, so the count follows the width.
    val adaptive = binding.scr04Adaptive
    val adaptiveManager = adaptive.layoutManager as GridLayoutManager
    adaptive.adapter = BlocksAdapter(itemId = R.id.scr_04_cell, count = 40, height = { 48 })
    val column = adaptive.context.dp(72 + 8)
    adaptive.addOnLayoutChangeListener { _, left, _, right, _, _, _, _, _ ->
        val columns = ((right - left - adaptive.paddingLeft - adaptive.paddingRight) / column).coerceAtLeast(1)
        if (columns != adaptiveManager.spanCount) adaptive.post { adaptiveManager.spanCount = columns }
    }

    // Two rows that scroll sideways: each cell is as tall as its row.
    binding.scr04Horizontal.adapter = BlocksAdapter(itemId = R.id.scr_04_cell, count = 40, width = { 88 })

    binding.scr05Vertical.adapter = BlocksAdapter(
        itemId = R.id.scr_05_cell,
        count = 40,
        height = { unevenSize(it) },
        fullSpan = { it == 5 },
        label = { if (it == 5) "6: full line" else "${it + 1}" },
    )
    binding.scr05Horizontal.adapter = BlocksAdapter(itemId = R.id.scr_05_cell, count = 40, width = { unevenSize(it) })
}

/** A size in dp that differs from cell to cell but is the same on every run. */
private fun unevenSize(index: Int): Int = 48 + (index * 37 % 5) * 20
