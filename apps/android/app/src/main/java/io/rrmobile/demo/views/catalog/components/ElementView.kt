package io.rrmobile.demo.views.catalog.components

import android.content.Context
import android.util.AttributeSet
import android.view.LayoutInflater
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView
import io.rrmobile.demo.R
import io.rrmobile.demo.views.ui.dp

/**
 * One catalog element: its ID, a title, a note, and under them the element itself, which is
 * whatever the layout puts inside this view. It is the twin of Element in the Compose catalog.
 *
 * ```xml
 * <io.rrmobile.demo.views.catalog.components.ElementView
 *     android:id="@+id/txt_01"
 *     android:layout_width="match_parent"
 *     android:layout_height="wrap_content"
 *     app:elementId="TXT-01"
 *     app:elementTitle="TextView"
 *     app:elementNote="Every style of the type scale.">
 *     ...
 * </io.rrmobile.demo.views.catalog.components.ElementView>
 * ```
 *
 * The view's own `android:id` is the row's ID in lowercase with an underscore, such as `txt_01`:
 * that name is what the recorder knows the row by. Parts inside a row have IDs that start with
 * the row's, such as `btn_05_small`.
 */
class ElementView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
) : LinearLayout(context, attrs) {

    init {
        orientation = VERTICAL
        setPadding(paddingLeft, context.dp(16), paddingRight, context.dp(16))
        LayoutInflater.from(context).inflate(R.layout.views_catalog_element_header, this, true)
        val values = context.obtainStyledAttributes(attrs, R.styleable.ElementView)
        findViewById<TextView>(R.id.element_code).text = values.getString(R.styleable.ElementView_elementId)
        findViewById<TextView>(R.id.element_title).text = values.getString(R.styleable.ElementView_elementTitle)
        val note = values.getString(R.styleable.ElementView_elementNote)
        findViewById<TextView>(R.id.element_note).apply {
            text = note
            visibility = if (note.isNullOrEmpty()) View.GONE else View.VISIBLE
        }
        values.recycle()
    }
}
