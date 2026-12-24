package io.rrmobile.demo.kmp.shop.components

import io.rrmobile.demo.kmp.platform.fixed
import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.IconToggleButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.painter.ColorPainter
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import coil3.compose.AsyncImage
import io.rrmobile.demo.kmp.shop.LocalShopState
import io.rrmobile.demo.kmp.shop.data.Product
import io.rrmobile.demo.kmp.shop.data.formatPrice
import io.rrmobile.demo.kmp.shop.sharedPhotoModifier
import io.rrmobile.demo.kmp.sdk.rrCoilImageUrl

/** A text wordmark with an accent dot. The shop has no real name yet (decision 19). */
@Composable
fun ShopWordmark(modifier: Modifier = Modifier) {
    Row(modifier = modifier, verticalAlignment = Alignment.CenterVertically) {
        Text(
            text = "SHOP",
            style = MaterialTheme.typography.titleMedium.copy(letterSpacing = 6.sp),
        )
        Spacer(Modifier.width(2.dp))
        Box(
            modifier = Modifier
                .size(8.dp)
                .background(color = MaterialTheme.colorScheme.tertiary, shape = CircleShape),
        )
    }
}

/**
 * A network image (GFX-03) loaded with Coil. The product renders have transparent backgrounds,
 * so they sit on a soft backdrop that also shows while the image loads or when it fails.
 *
 * The recorder never reads pixels, so it records the address the picture came from, and a
 * replay loads the picture from there. The SDK's Coil module reads that address from Coil by
 * itself; on Android, where it does not, the marker gives it (sdk/Markers.kt).
 */
@Composable
fun ShopImage(
    url: String,
    contentDescription: String?,
    modifier: Modifier = Modifier,
    contentScale: ContentScale = ContentScale.Fit,
    imagePadding: Dp = 12.dp,
    imageModifier: Modifier = Modifier,
) {
    val backdrop = MaterialTheme.colorScheme.surfaceContainerHigh
    Box(modifier = modifier.background(backdrop)) {
        AsyncImage(
            model = url,
            contentDescription = contentDescription,
            placeholder = ColorPainter(backdrop),
            error = ColorPainter(backdrop),
            contentScale = contentScale,
            modifier = imageModifier
                .fillMaxSize()
                .padding(imagePadding)
                .rrCoilImageUrl(url),
        )
    }
}

/** The price, and the old price struck through when the product is on sale. */
@Composable
fun PriceText(product: Product, modifier: Modifier = Modifier, large: Boolean = false) {
    val style = if (large) MaterialTheme.typography.headlineSmall else MaterialTheme.typography.titleSmall
    Row(modifier = modifier, verticalAlignment = Alignment.Bottom) {
        Text(
            text = formatPrice(product.price),
            style = style,
            maxLines = 1,
            softWrap = false,
            color = if (product.onSale) MaterialTheme.colorScheme.tertiary else MaterialTheme.colorScheme.onSurface,
        )
        val oldPrice = product.oldPrice
        if (oldPrice != null) {
            Spacer(Modifier.width(6.dp))
            Text(
                text = formatPrice(oldPrice),
                style = MaterialTheme.typography.bodySmall,
                maxLines = 1,
                softWrap = false,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textDecoration = TextDecoration.LineThrough,
            )
        }
    }
}

/** A star and the average rating, such as "4.6 (128)". */
@Composable
fun RatingText(rating: Float, count: Int, modifier: Modifier = Modifier) {
    Row(modifier = modifier, verticalAlignment = Alignment.CenterVertically) {
        Icon(
            painter = painterResource(Res.drawable.ic_star),
            contentDescription = null,
            tint = MaterialTheme.colorScheme.tertiary,
            modifier = Modifier.size(14.dp),
        )
        Spacer(Modifier.width(3.dp))
        Text(
            text = rating.fixed(1) + " ($count)",
            style = MaterialTheme.typography.labelMedium,
            maxLines = 1,
            softWrap = false,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

/** The wishlist heart (BTN-03): an icon toggle button, checked when the product is saved. */
@Composable
fun FavoriteToggle(productNumber: Int, modifier: Modifier = Modifier, tag: String) {
    val shopState = LocalShopState.current
    val checked = productNumber in shopState.favorites
    IconToggleButton(
        checked = checked,
        onCheckedChange = { shopState.toggleFavorite(productNumber) },
        colors = IconButtonDefaults.iconToggleButtonColors(
            checkedContentColor = MaterialTheme.colorScheme.tertiary,
        ),
        modifier = modifier.testTag(tag),
    ) {
        Icon(
            painter = painterResource(if (checked) Res.drawable.ic_favorite else Res.drawable.ic_favorite_border),
            contentDescription = if (checked) "Remove from wishlist" else "Add to wishlist",
        )
    }
}

/** A small label in a pill, such as "New" or "Sale". */
@Composable
fun Tag(text: String, modifier: Modifier = Modifier, accent: Boolean = false) {
    Surface(
        shape = MaterialTheme.shapes.extraSmall,
        color = if (accent) MaterialTheme.colorScheme.tertiary else MaterialTheme.colorScheme.primary,
        contentColor = if (accent) MaterialTheme.colorScheme.onTertiary else MaterialTheme.colorScheme.onPrimary,
        modifier = modifier,
    ) {
        Text(
            text = text.uppercase(),
            style = MaterialTheme.typography.labelSmall.copy(letterSpacing = 1.sp),
            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp),
        )
    }
}

/**
 * A product in a grid or a row: photo, wishlist heart, brand, name, price and rating.
 * [from] names where the card is, so its photo can move into the details screen.
 */
@Composable
fun ProductCard(
    product: Product,
    from: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    tagPrefix: String,
) {
    Column(
        modifier = modifier
            .clip(MaterialTheme.shapes.medium)
            .clickable(onClick = onClick)
            .testTag("$tagPrefix-product-${product.number}"),
    ) {
        Box {
            ShopImage(
                url = product.photos.first(),
                contentDescription = product.name,
                modifier = Modifier
                    .fillMaxWidth()
                    .aspectRatio(0.8f)
                    .clip(MaterialTheme.shapes.medium),
                imageModifier = sharedPhotoModifier(product.number, from),
            )
            Row(
                modifier = Modifier
                    .padding(8.dp)
                    .align(Alignment.TopStart),
                horizontalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                if (product.isNew) Tag(text = "New")
                if (product.onSale) Tag(text = "Sale", accent = true)
            }
            FavoriteToggle(
                productNumber = product.number,
                modifier = Modifier.align(Alignment.TopEnd),
                tag = "$tagPrefix-favorite-${product.number}",
            )
        }
        Spacer(Modifier.height(8.dp))
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 4.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = product.brand.uppercase(),
                style = MaterialTheme.typography.labelSmall.copy(letterSpacing = 1.sp),
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                modifier = Modifier.weight(1f),
            )
            RatingText(rating = product.rating, count = product.reviewCount)
        }
        Text(
            text = product.name,
            style = MaterialTheme.typography.bodyMedium,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.padding(horizontal = 4.dp),
        )
        Spacer(Modifier.height(2.dp))
        PriceText(product = product, modifier = Modifier.padding(horizontal = 4.dp))
        Spacer(Modifier.height(8.dp))
    }
}
