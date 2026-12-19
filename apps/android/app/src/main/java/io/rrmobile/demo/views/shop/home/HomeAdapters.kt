package io.rrmobile.demo.views.shop.home

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.annotation.IdRes
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.databinding.ViewsShopHomeHeroItemBinding
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.loadImage

/** One card of the home screen's carousel. [id] is the card's view ID. */
internal data class Hero(
    val slot: String,
    val kicker: String,
    val title: String,
    val categoryId: String,
    @IdRes val id: Int,
)

/** SCR-09: the cards of the carousel. */
internal class HeroAdapter(
    private val heroes: List<Hero>,
    private val onOpen: (Hero) -> Unit,
) : RecyclerView.Adapter<HeroAdapter.Holder>() {

    class Holder(val binding: ViewsShopHomeHeroItemBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = heroes.size

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val binding = ViewsShopHomeHeroItemBinding.inflate(LayoutInflater.from(parent.context), parent, false)
        val card = binding.root
        val caption = binding.shp04HeroCaption
        val smallest = card.context.dp(SMALLEST_CARD_DP)
        // The caption follows the visible part of the card and fades out as the card shrinks.
        card.setOnMaskChangedListener { mask ->
            val rightToLeft = card.layoutDirection == View.LAYOUT_DIRECTION_RTL
            caption.translationX = if (rightToLeft) mask.right - card.width else mask.left
            val range = card.width - smallest
            caption.alpha = if (range <= 0f) 1f else ((mask.width() - smallest) / range).coerceIn(0f, 1f)
        }
        return Holder(binding)
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        val hero = heroes[position]
        val binding = holder.binding
        binding.root.id = hero.id
        binding.shp04HeroPhoto.loadImage(DemoImages.url(hero.slot))
        binding.shp04HeroKicker.text = hero.kicker
        binding.shp04HeroTitle.text = hero.title
        binding.root.setOnClickListener { onOpen(hero) }
    }

    private companion object {
        /** About how narrow the carousel makes a card at its edge. */
        const val SMALLEST_CARD_DP = 56f
    }
}

/**
 * The one item above the product grid. The fragment makes the view and keeps it, so the
 * carousel and the "New in" row stay where the user left them while the grid scrolls.
 */
internal class HeaderAdapter(private val header: View) : RecyclerView.Adapter<RecyclerView.ViewHolder>() {

    override fun getItemCount(): Int = 1

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RecyclerView.ViewHolder =
        object : RecyclerView.ViewHolder(header) {}

    override fun onBindViewHolder(holder: RecyclerView.ViewHolder, position: Int) = Unit
}
