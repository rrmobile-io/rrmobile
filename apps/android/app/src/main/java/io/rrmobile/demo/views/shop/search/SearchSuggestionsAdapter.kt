package io.rrmobile.demo.views.shop.search

import android.graphics.Typeface
import android.text.SpannableString
import android.text.Spanned
import android.text.style.StyleSpan
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.button.MaterialButton
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopSearchLabelBinding
import io.rrmobile.demo.databinding.ViewsShopSearchNoteBinding
import io.rrmobile.demo.databinding.ViewsShopSearchSuggestionBinding
import io.rrmobile.demo.shop.data.ShopAccount

/** One row of the search view. */
internal sealed interface SuggestionRow {
    /** A heading, such as "Recent searches". */
    data class Label(val text: String) : SuggestionRow

    /** A search made before. Its button forgets it. */
    data class Recent(val text: String) : SuggestionRow
    data class Popular(val text: String) : SuggestionRow

    /** Something in the shop that is like what was [typed]. Its button puts it in the field. */
    data class Match(val text: String, val typed: String) : SuggestionRow

    /** Nothing in the shop is like what was typed. */
    data object NoMatch : SuggestionRow
}

/** INP-13: what the search view shows: recent and popular searches, or suggestions as you type. */
internal fun suggestionRows(typed: String, recent: List<String>): List<SuggestionRow> = buildList {
    if (typed.isBlank()) {
        if (recent.isNotEmpty()) {
            add(SuggestionRow.Label("Recent searches"))
            recent.forEach { add(SuggestionRow.Recent(it)) }
        }
        add(SuggestionRow.Label("Popular right now"))
        ShopAccount.popularSearches.forEach { add(SuggestionRow.Popular(it)) }
    } else {
        val suggestions = suggestionsFor(typed)
        if (suggestions.isEmpty()) add(SuggestionRow.NoMatch)
        suggestions.forEach { add(SuggestionRow.Match(it, typed.trim())) }
    }
}

/** The list inside the search view. */
internal class SearchSuggestionsAdapter(
    private val onPick: (String) -> Unit,
    private val onFillIn: (String) -> Unit,
    private val onForget: (String) -> Unit,
) : ListAdapter<SuggestionRow, RecyclerView.ViewHolder>(Diff) {

    private class LabelHolder(val binding: ViewsShopSearchLabelBinding) : RecyclerView.ViewHolder(binding.root)
    private class SuggestionHolder(val binding: ViewsShopSearchSuggestionBinding) : RecyclerView.ViewHolder(binding.root)
    private class NoteHolder(view: View) : RecyclerView.ViewHolder(view)

    override fun getItemViewType(position: Int): Int = when (getItem(position)) {
        is SuggestionRow.Label -> R.layout.views_shop_search_label
        SuggestionRow.NoMatch -> R.layout.views_shop_search_note
        else -> R.layout.views_shop_search_suggestion
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecyclerView.ViewHolder {
        val inflater = LayoutInflater.from(parent.context)
        return when (viewType) {
            R.layout.views_shop_search_label -> LabelHolder(ViewsShopSearchLabelBinding.inflate(inflater, parent, false))
            R.layout.views_shop_search_note -> NoteHolder(ViewsShopSearchNoteBinding.inflate(inflater, parent, false).root)
            else -> SuggestionHolder(ViewsShopSearchSuggestionBinding.inflate(inflater, parent, false))
        }
    }

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int) {
        when (val row = getItem(position)) {
            is SuggestionRow.Label -> (holder as LabelHolder).binding.root.text = row.text
            is SuggestionRow.Recent -> bind(
                (holder as SuggestionHolder).binding,
                icon = R.drawable.ic_history,
                text = row.text,
                pick = row.text,
                action = R.drawable.ic_close,
                actionLabel = "Forget “${row.text}”",
                onAction = { onForget(row.text) },
            )
            is SuggestionRow.Popular -> bind(
                (holder as SuggestionHolder).binding,
                icon = R.drawable.ic_search,
                text = row.text,
                pick = row.text,
            )
            is SuggestionRow.Match -> bind(
                (holder as SuggestionHolder).binding,
                icon = R.drawable.ic_search,
                text = highlight(row.text, row.typed),
                pick = row.text,
                action = R.drawable.ic_north_west,
                actionLabel = "Put “${row.text}” in the search field",
                onAction = { onFillIn(row.text) },
            )
            SuggestionRow.NoMatch -> Unit
        }
    }

    private fun bind(
        binding: ViewsShopSearchSuggestionBinding,
        icon: Int,
        text: CharSequence,
        pick: String,
        action: Int? = null,
        actionLabel: String? = null,
        onAction: (() -> Unit)? = null,
    ) {
        binding.shp06SuggestionIcon.setImageResource(icon)
        binding.shp06SuggestionText.text = text
        binding.root.setOnClickListener { onPick(pick) }
        val button = binding.shp06SuggestionAction as MaterialButton
        button.visibility = if (action == null) View.GONE else View.VISIBLE
        if (action != null) button.setIconResource(action)
        button.contentDescription = actionLabel
        button.setOnClickListener { onAction?.invoke() }
    }

    /** The typed part of a suggestion in bold. */
    private fun highlight(text: String, typed: String): CharSequence {
        val start = text.lowercase().indexOf(typed.lowercase())
        if (start < 0 || typed.isEmpty()) return text
        return SpannableString(text).apply {
            setSpan(StyleSpan(Typeface.BOLD), start, start + typed.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
    }

    private object Diff : DiffUtil.ItemCallback<SuggestionRow>() {
        override fun areItemsTheSame(old: SuggestionRow, new: SuggestionRow): Boolean = when {
            old is SuggestionRow.Label && new is SuggestionRow.Label -> old.text == new.text
            old is SuggestionRow.Recent && new is SuggestionRow.Recent -> old.text == new.text
            old is SuggestionRow.Popular && new is SuggestionRow.Popular -> old.text == new.text
            old is SuggestionRow.Match && new is SuggestionRow.Match -> old.text == new.text
            else -> old == new
        }

        override fun areContentsTheSame(old: SuggestionRow, new: SuggestionRow): Boolean = old == new
    }
}
