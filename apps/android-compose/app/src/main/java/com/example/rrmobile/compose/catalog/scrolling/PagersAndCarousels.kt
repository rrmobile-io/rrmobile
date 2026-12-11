package com.example.rrmobile.compose.catalog.scrolling

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.VerticalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.carousel.CarouselParallaxScrollEffectState
import androidx.compose.material3.carousel.HorizontalCenteredHeroCarousel
import androidx.compose.material3.carousel.HorizontalMultiBrowseCarousel
import androidx.compose.material3.carousel.HorizontalUncontainedCarousel
import androidx.compose.material3.carousel.carouselParallaxScrollEffect
import androidx.compose.material3.carousel.rememberCarouselState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.components.Block
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.DemoFrame
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.shop.components.ShopImage
import com.example.rrmobile.compose.shop.data.DemoImages
import com.example.rrmobile.compose.shop.data.ShopData

/** One dot for each page; the current page's dot is darker. */
@Composable
private fun PageDots(count: Int, current: Int, vertical: Boolean, modifier: Modifier = Modifier) {
    val spacing = Arrangement.spacedBy(6.dp)
    val dots: @Composable () -> Unit = {
        repeat(count) { page ->
            val color = if (page == current) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant
            Box(modifier = Modifier.size(8.dp).background(color = color, shape = CircleShape))
        }
    }
    val described = modifier.semantics { contentDescription = "Page ${current + 1} of $count" }
    if (vertical) {
        Column(modifier = described, verticalArrangement = spacing) { dots() }
    } else {
        Row(modifier = described, horizontalArrangement = spacing) { dots() }
    }
}

@Composable
internal fun Pagers() {
    Element(id = "SCR-08", title = "HorizontalPager, VerticalPager") {
        val pages = 5

        Caption(text = "HorizontalPager: one page at a time, with the edges of its neighbors showing")
        val horizontalState = rememberPagerState(pageCount = { pages })
        HorizontalPager(
            state = horizontalState,
            modifier = Modifier.fillMaxWidth().testTag("SCR-08-horizontal"),
            contentPadding = PaddingValues(horizontal = 32.dp),
            pageSpacing = 12.dp,
        ) { page ->
            Block(label = "Page ${page + 1}", tone = page, modifier = Modifier.fillMaxWidth().height(120.dp))
        }
        Row(
            modifier = Modifier.fillMaxWidth().padding(top = 12.dp),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            PageDots(
                count = pages,
                current = horizontalState.currentPage,
                vertical = false,
                modifier = Modifier.testTag("SCR-08-horizontal-dots"),
            )
        }

        Caption(text = "VerticalPager, with its dots at the side")
        val verticalState = rememberPagerState(pageCount = { pages })
        DemoFrame(height = 168.dp) {
            VerticalPager(
                state = verticalState,
                modifier = Modifier.fillMaxSize().testTag("SCR-08-vertical"),
            ) { page ->
                Block(label = "Page ${page + 1}", tone = page, modifier = Modifier.fillMaxSize().padding(12.dp))
            }
            PageDots(
                count = pages,
                current = verticalState.currentPage,
                vertical = true,
                modifier = Modifier.align(Alignment.CenterEnd).padding(end = 24.dp).testTag("SCR-08-vertical-dots"),
            )
        }
    }
}

@Composable
internal fun Carousels() {
    Element(
        id = "SCR-09",
        title = "Carousels",
        note = "The photos are the shop's product photos, loaded from the network.",
    ) {
        val products = remember { ShopData.products.take(8) }
        val shape = MaterialTheme.shapes.extraLarge

        Caption(text = "HorizontalMultiBrowseCarousel: large, medium and small items")
        HorizontalMultiBrowseCarousel(
            state = rememberCarouselState { products.size },
            preferredItemWidth = 180.dp,
            modifier = Modifier.fillMaxWidth().testTag("SCR-09-multi-browse"),
            itemSpacing = 8.dp,
        ) { index ->
            val product = products[index]
            ShopImage(
                url = DemoImages.product(product.number),
                contentDescription = product.name,
                modifier = Modifier.height(180.dp).maskClip(shape),
                contentScale = ContentScale.Crop,
                imagePadding = 0.dp,
            )
        }

        Caption(text = "HorizontalUncontainedCarousel: every item keeps its width and the last one runs off the edge")
        HorizontalUncontainedCarousel(
            state = rememberCarouselState { products.size },
            itemWidth = 140.dp,
            modifier = Modifier.fillMaxWidth().testTag("SCR-09-uncontained"),
            itemSpacing = 8.dp,
        ) { index ->
            val product = products[index]
            ShopImage(
                url = DemoImages.product(product.number, angle = 'b'),
                contentDescription = product.name,
                modifier = Modifier.height(160.dp).maskClip(shape),
                contentScale = ContentScale.Crop,
                imagePadding = 0.dp,
            )
        }

        Caption(text = "HorizontalCenteredHeroCarousel: one large item between two small ones")
        HorizontalCenteredHeroCarousel(
            state = rememberCarouselState { products.size },
            modifier = Modifier.fillMaxWidth().testTag("SCR-09-hero"),
            itemSpacing = 8.dp,
        ) { index ->
            val product = products[index]
            ShopImage(
                url = DemoImages.product(product.number, angle = 'c'),
                contentDescription = product.name,
                modifier = Modifier.height(200.dp).maskClip(shape),
                contentScale = ContentScale.Crop,
                imagePadding = 0.dp,
            )
        }

        Caption(text = "carouselParallaxScrollEffect on a LazyRow (experimental): each photo slides inside its frame")
        val rowState = rememberLazyListState()
        val parallax = remember(rowState) { CarouselParallaxScrollEffectState(rowState) }
        LazyRow(
            state = rowState,
            modifier = Modifier.fillMaxWidth().testTag("SCR-09-parallax"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            itemsIndexed(items = products, key = { _, product -> product.number }) { index, product ->
                ShopImage(
                    url = DemoImages.product(product.number),
                    contentDescription = product.name,
                    modifier = Modifier
                        .width(if (index % 2 == 0) 220.dp else 150.dp)
                        .height(160.dp)
                        .carouselParallaxScrollEffect(index = index, state = parallax, shape = shape),
                    contentScale = ContentScale.Crop,
                    imagePadding = 0.dp,
                )
            }
        }
        Text(
            text = "Drag any of the four sideways.",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(top = 8.dp),
        )
    }
}
