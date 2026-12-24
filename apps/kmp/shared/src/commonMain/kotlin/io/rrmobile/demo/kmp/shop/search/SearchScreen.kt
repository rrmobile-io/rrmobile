package io.rrmobile.demo.kmp.shop.search

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import io.rrmobile.demo.kmp.platform.systemGestureExclusion
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.text.input.setTextAndPlaceCursorAtEnd
import androidx.compose.material3.AppBarWithSearch
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Button
import androidx.compose.material3.ExpandedFullScreenSearchBar
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.InputChip
import androidx.compose.material3.InputChipDefaults
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.RangeSlider
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SearchBarDefaults
import androidx.compose.material3.SearchBarValue
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.SheetValue
import androidx.compose.material3.rememberBottomSheetState
import androidx.compose.material3.rememberRangeSliderState
import androidx.compose.material3.rememberSearchBarState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.listSaver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.shop.LocalShopState
import io.rrmobile.demo.kmp.shop.ShopTab
import io.rrmobile.demo.kmp.shop.components.ProductCard
import io.rrmobile.demo.kmp.shop.components.ShopTabBar
import io.rrmobile.demo.kmp.shop.data.Product
import io.rrmobile.demo.kmp.shop.data.ProductColor
import io.rrmobile.demo.kmp.shop.data.ShopAccount
import io.rrmobile.demo.kmp.shop.data.ShopData
import kotlinx.coroutines.launch

/** The price range the filter's slider covers, in whole dollars. */
private const val PRICE_FLOOR = 0f
private const val PRICE_CEILING = 300f

/** Colour groups the filter offers. Each product colour falls into one, worked out from its swatch. */
private enum class ColorGroup(val label: String, val swatch: Color) {
    Black("Black", Color(0xFF1B1B1B)),
    White("White", Color(0xFFF4F1EA)),
    Neutral("Neutral", Color(0xFFC9B79C)),
    Red("Red", Color(0xFFC0392B)),
    Pink("Pink", Color(0xFFE8A0B4)),
    Yellow("Yellow", Color(0xFFE2B33C)),
    Green("Green", Color(0xFF4F8A5B)),
    Blue("Blue", Color(0xFF3D6FB6)),
}

private fun ProductColor.group(): ColorGroup {
    // Hue in degrees, saturation and value from 0 to 1.
    val max = maxOf(swatch.red, swatch.green, swatch.blue)
    val min = minOf(swatch.red, swatch.green, swatch.blue)
    val delta = max - min
    val value = max
    val saturation = if (max == 0f) 0f else delta / max
    val hue = when {
        delta == 0f -> 0f
        max == swatch.red -> 60f * (((swatch.green - swatch.blue) / delta).mod(6f))
        max == swatch.green -> 60f * ((swatch.blue - swatch.red) / delta + 2f)
        else -> 60f * ((swatch.red - swatch.green) / delta + 4f)
    }
    return when {
        value < 0.25f -> ColorGroup.Black
        saturation < 0.12f && value > 0.85f -> ColorGroup.White
        saturation < 0.30f -> ColorGroup.Neutral
        hue < 15f || hue >= 345f -> ColorGroup.Red
        hue >= 290f -> ColorGroup.Pink
        hue < 70f -> ColorGroup.Yellow
        hue < 170f -> ColorGroup.Green
        else -> ColorGroup.Blue
    }
}

/** What the filter sheet sets. Saved across rotation as a list of plain values. */
@Immutable
private data class SearchFilters(
    val minPrice: Float = PRICE_FLOOR,
    val maxPrice: Float = PRICE_CEILING,
    val sizes: Set<String> = emptySet(),
    val colors: Set<ColorGroup> = emptySet(),
    val onSaleOnly: Boolean = false,
    val newOnly: Boolean = false,
) {
    val activeCount: Int
        get() = listOf(minPrice > PRICE_FLOOR || maxPrice < PRICE_CEILING, sizes.isNotEmpty(), colors.isNotEmpty(), onSaleOnly, newOnly)
            .count { it }

    fun matches(product: Product): Boolean =
        product.price / 100f in minPrice..maxPrice &&
            (sizes.isEmpty() || product.sizes.any { it in sizes }) &&
            (colors.isEmpty() || product.colors.any { it.group() in colors }) &&
            (!onSaleOnly || product.onSale) &&
            (!newOnly || product.isNew)

    companion object {
        val Saver = listSaver<SearchFilters, Any>(
            save = { listOf(it.minPrice, it.maxPrice, ArrayList(it.sizes), ArrayList(it.colors.map(ColorGroup::name)), it.onSaleOnly, it.newOnly) },
            restore = {
                @Suppress("UNCHECKED_CAST")
                SearchFilters(
                    minPrice = it[0] as Float,
                    maxPrice = it[1] as Float,
                    sizes = (it[2] as List<String>).toSet(),
                    colors = (it[3] as List<String>).map(ColorGroup::valueOf).toSet(),
                    onSaleOnly = it[4] as Boolean,
                    newOnly = it[5] as Boolean,
                )
            },
        )
    }
}

/** Every word of the query must appear in the product's name, brand, category, colours or description. */
private fun Product.matches(query: String): Boolean {
    if (query.isBlank()) return true
    val text = listOf(name, brand, ShopData.category(categoryId).name, description, colors.joinToString { it.name })
        .joinToString(" ")
        .lowercase()
    return query.lowercase().split(' ').filter { it.isNotBlank() }.all { word -> text.contains(word.trimEnd('s')) }
}

/** Up to eight suggestions for what has been typed: categories first, then brands, then products. */
private fun suggestionsFor(typed: String): List<String> {
    val needle = typed.trim().lowercase()
    if (needle.isEmpty()) return emptyList()
    val candidates = ShopData.categories.map { it.name } +
        ShopData.products.map { it.brand }.distinct() +
        ShopData.products.map { it.name }
    return candidates.filter { it.lowercase().contains(needle) }.distinct().take(8)
}

/**
 * SHP-06: search with filters. A top app bar with a search field (INP-12) that expands to a
 * full-screen search in its own window (INP-13), with recent searches and suggestions. A filter
 * sheet (OVL-06) holds a price range slider (SEL-05), size chips (SEL-08), colour swatches and
 * switches (SEL-03). "Search by photo" opens the camera (PLC-06). The search text is typed input.
 */
@Composable
fun SearchScreen(
    expandAtStart: Boolean,
    onBack: () -> Unit,
    onOpenProduct: (Int, String) -> Unit,
    onSearchByPhoto: () -> Unit,
    onOpenTab: (ShopTab) -> Unit,
    onOpenSettings: () -> Unit,
) {
    val shopState = LocalShopState.current
    val searchBarState = rememberSearchBarState()
    val textFieldState = rememberTextFieldState()
    val scope = rememberCoroutineScope()
    var query by rememberSaveable { mutableStateOf("") }
    var filters by rememberSaveable(stateSaver = SearchFilters.Saver) { mutableStateOf(SearchFilters()) }
    var showFilters by rememberSaveable { mutableStateOf(false) }
    var startHandled by rememberSaveable { mutableStateOf(false) }
    val expanded = searchBarState.currentValue == SearchBarValue.Expanded

    LaunchedEffect(Unit) {
        if (expandAtStart && !startHandled) searchBarState.animateToExpanded()
        startHandled = true
    }

    // A photo search comes back with a query for the photo, like a typed search.
    LaunchedEffect(shopState.photoSearchQuery) {
        val fromPhoto = shopState.photoSearchQuery ?: return@LaunchedEffect
        query = fromPhoto
        textFieldState.setTextAndPlaceCursorAtEnd(fromPhoto)
        shopState.photoSearchQuery = null
    }

    val submit: (String) -> Unit = { text ->
        query = text.trim()
        textFieldState.setTextAndPlaceCursorAtEnd(query)
        shopState.recordSearch(query)
        scope.launch { searchBarState.animateToCollapsed() }
    }
    val searchByPhoto: () -> Unit = {
        scope.launch {
            searchBarState.animateToCollapsed()
            onSearchByPhoto()
        }
    }

    val inputField = @Composable {
        SearchBarDefaults.InputField(
            textFieldState = textFieldState,
            searchBarState = searchBarState,
            onSearch = { submit(it) },
            placeholder = { Text(text = "Search the shop") },
            leadingIcon = {
                if (expanded) {
                    IconButton(onClick = { scope.launch { searchBarState.animateToCollapsed() } }) {
                        Icon(painter = painterResource(Res.drawable.ic_arrow_back), contentDescription = "Close search")
                    }
                } else {
                    Icon(painter = painterResource(Res.drawable.ic_search), contentDescription = null)
                }
            },
            trailingIcon = {
                Row {
                    if (textFieldState.text.isNotEmpty()) {
                        IconButton(
                            onClick = {
                                textFieldState.setTextAndPlaceCursorAtEnd("")
                                if (!expanded) query = ""
                            },
                            modifier = Modifier.testTag("SHP-06-clear"),
                        ) {
                            Icon(painter = painterResource(Res.drawable.ic_close), contentDescription = "Clear")
                        }
                    }
                    IconButton(onClick = searchByPhoto, modifier = Modifier.testTag("SHP-06-photo")) {
                        Icon(painter = painterResource(Res.drawable.ic_photo_camera), contentDescription = "Search by photo")
                    }
                }
            },
            modifier = Modifier.testTag("SHP-06-search-field"),
        )
    }

    val results = remember(query, filters) {
        ShopData.products.filter { it.matches(query) && filters.matches(it) }
    }

    Scaffold(
        topBar = {
            AppBarWithSearch(
                state = searchBarState,
                inputField = inputField,
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(painter = painterResource(Res.drawable.ic_arrow_back), contentDescription = "Back")
                    }
                },
                actions = {
                    IconButton(onClick = { showFilters = true }, modifier = Modifier.testTag("SHP-06-filters")) {
                        BadgedBox(
                            badge = {
                                if (filters.activeCount > 0) {
                                    Badge(containerColor = MaterialTheme.colorScheme.tertiary) { Text(text = filters.activeCount.toString()) }
                                }
                            },
                        ) {
                            Icon(painter = painterResource(Res.drawable.ic_filter_list), contentDescription = "Filters")
                        }
                    }
                    IconButton(onClick = onOpenSettings) {
                        Icon(painter = painterResource(Res.drawable.ic_tune), contentDescription = "Settings and SDK panel")
                    }
                },
            )
        },
        bottomBar = { ShopTabBar(selected = ShopTab.Search, onSelect = onOpenTab) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        LazyVerticalGrid(
            columns = GridCells.Adaptive(minSize = 156.dp),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = padding.calculateTopPadding() + 8.dp, bottom = padding.calculateBottomPadding() + 24.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalArrangement = Arrangement.spacedBy(20.dp),
            modifier = Modifier
                .fillMaxSize()
                .testTag("SHP-06-results"),
        ) {
            item(span = { GridItemSpan(maxLineSpan) }) {
                ResultsHeader(
                    query = query,
                    count = results.size,
                    filters = filters,
                    onFiltersChange = { filters = it },
                    onClearQuery = {
                        query = ""
                        textFieldState.setTextAndPlaceCursorAtEnd("")
                    },
                )
            }
            if (results.isEmpty()) {
                item(span = { GridItemSpan(maxLineSpan) }) {
                    NoResults(
                        onClear = {
                            filters = SearchFilters()
                            query = ""
                            textFieldState.setTextAndPlaceCursorAtEnd("")
                        },
                    )
                }
            }
            items(results, key = { it.number }) { product ->
                ProductCard(
                    product = product,
                    from = "search",
                    onClick = { onOpenProduct(product.number, "search") },
                    tagPrefix = "SHP-06",
                    modifier = Modifier.animateItem(),
                )
            }
        }
    }

    ExpandedFullScreenSearchBar(state = searchBarState, inputField = inputField) {
        SearchSuggestions(
            typed = textFieldState.text.toString(),
            recent = shopState.recentSearches,
            onPick = submit,
            onFillIn = { textFieldState.setTextAndPlaceCursorAtEnd("$it ") },
            onForget = { shopState.recentSearches.remove(it) },
        )
    }

    if (showFilters) {
        FilterSheet(
            initial = filters,
            resultCountFor = { candidate -> ShopData.products.count { it.matches(query) && candidate.matches(it) } },
            onApply = {
                filters = it
                showFilters = false
            },
            onDismiss = { showFilters = false },
        )
    }
}

@Composable
private fun ResultsHeader(
    query: String,
    count: Int,
    filters: SearchFilters,
    onFiltersChange: (SearchFilters) -> Unit,
    onClearQuery: () -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(
            text = when {
                query.isBlank() && filters.activeCount == 0 -> "Everything in the shop"
                query.isBlank() -> resultCount(count)
                else -> resultCount(count) + " for “$query”"
            },
            style = MaterialTheme.typography.titleLarge,
            modifier = Modifier.testTag("SHP-06-result-count"),
        )
        // The active filters as removable chips, so each can go without opening the sheet.
        val chips = buildList<Pair<String, () -> Unit>> {
            if (query.isNotBlank()) add("“$query”" to onClearQuery)
            if (filters.minPrice > PRICE_FLOOR || filters.maxPrice < PRICE_CEILING) {
                add("$${filters.minPrice.toInt()} to $${filters.maxPrice.toInt()}" to { onFiltersChange(filters.copy(minPrice = PRICE_FLOOR, maxPrice = PRICE_CEILING)) })
            }
            filters.sizes.forEach { size -> add("Size $size" to { onFiltersChange(filters.copy(sizes = filters.sizes - size)) }) }
            filters.colors.forEach { group -> add(group.label to { onFiltersChange(filters.copy(colors = filters.colors - group)) }) }
            if (filters.onSaleOnly) add("On sale" to { onFiltersChange(filters.copy(onSaleOnly = false)) })
            if (filters.newOnly) add("New in" to { onFiltersChange(filters.copy(newOnly = false)) })
        }
        if (chips.isNotEmpty()) {
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(chips, key = { it.first }) { (label, onRemove) ->
                    InputChip(
                        selected = true,
                        onClick = onRemove,
                        label = { Text(text = label) },
                        trailingIcon = {
                            Icon(
                                painter = painterResource(Res.drawable.ic_close),
                                contentDescription = "Remove",
                                modifier = Modifier.size(InputChipDefaults.IconSize),
                            )
                        },
                    )
                }
            }
        }
    }
}

private fun resultCount(count: Int) = if (count == 1) "1 result" else "$count results"

@Composable
private fun NoResults(onClear: () -> Unit) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 48.dp)
            .testTag("SHP-06-empty"),
    ) {
        Icon(
            painter = painterResource(Res.drawable.ic_search),
            contentDescription = null,
            tint = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.size(48.dp),
        )
        Spacer(Modifier.height(12.dp))
        Text(text = "Nothing matches", style = MaterialTheme.typography.titleMedium)
        Text(
            text = "Try fewer words or fewer filters.",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
        Spacer(Modifier.height(16.dp))
        OutlinedButton(onClick = onClear) { Text(text = "Clear search and filters") }
    }
}

/** INP-13: what the full-screen search shows: recent and popular searches, or suggestions as you type. */
@Composable
private fun SearchSuggestions(
    typed: String,
    recent: List<String>,
    onPick: (String) -> Unit,
    onFillIn: (String) -> Unit,
    onForget: (String) -> Unit,
) {
    LazyColumn(modifier = Modifier.fillMaxSize().testTag("SHP-06-suggestions")) {
        if (typed.isBlank()) {
            if (recent.isNotEmpty()) {
                item { SectionLabel("Recent searches") }
                items(recent, key = { "recent-$it" }) { text ->
                    ListItem(
                        onClick = { onPick(text) },
                        leadingContent = { Icon(painter = painterResource(Res.drawable.ic_history), contentDescription = null) },
                        trailingContent = {
                            IconButton(onClick = { onForget(text) }) {
                                Icon(painter = painterResource(Res.drawable.ic_close), contentDescription = "Forget “$text”")
                            }
                        },
                        modifier = Modifier.animateItem(),
                    ) { Text(text = text) }
                }
            }
            item { SectionLabel("Popular right now") }
            items(ShopAccount.popularSearches, key = { "popular-$it" }) { text ->
                ListItem(
                    onClick = { onPick(text) },
                    leadingContent = { Icon(painter = painterResource(Res.drawable.ic_search), contentDescription = null) },
                ) { Text(text = text) }
            }
        } else {
            val suggestions = suggestionsFor(typed)
            if (suggestions.isEmpty()) {
                item {
                    Text(
                        text = "No suggestions. Press search to look anyway.",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(16.dp),
                    )
                }
            }
            items(suggestions, key = { it }) { text ->
                ListItem(
                    onClick = { onPick(text) },
                    leadingContent = { Icon(painter = painterResource(Res.drawable.ic_search), contentDescription = null) },
                    trailingContent = {
                        IconButton(onClick = { onFillIn(text) }) {
                            Icon(painter = painterResource(Res.drawable.ic_north_west), contentDescription = "Put “$text” in the search field")
                        }
                    },
                ) { Text(text = highlight(text, typed.trim())) }
            }
        }
    }
}

/** The typed part of a suggestion in bold. */
private fun highlight(text: String, typed: String) = buildAnnotatedString {
    val start = text.lowercase().indexOf(typed.lowercase())
    if (start < 0 || typed.isEmpty()) {
        append(text)
        return@buildAnnotatedString
    }
    append(text.substring(0, start))
    withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append(text.substring(start, start + typed.length)) }
    append(text.substring(start + typed.length))
}

@Composable
private fun SectionLabel(text: String) {
    Text(
        text = text,
        style = MaterialTheme.typography.labelLarge,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 16.dp, bottom = 4.dp),
    )
}

/**
 * OVL-06: a modal sheet that opens half way and drags to full height. The filters change only
 * when "Show" is pressed; dismissing the sheet drops the changes.
 */
@Composable
private fun FilterSheet(
    initial: SearchFilters,
    resultCountFor: (SearchFilters) -> Int,
    onApply: (SearchFilters) -> Unit,
    onDismiss: () -> Unit,
) {
    // Half height first; drag up for full height, down to close.
    val sheetState = rememberBottomSheetState(
        initialValue = SheetValue.Hidden,
        enabledValues = setOf(SheetValue.Hidden, SheetValue.PartiallyExpanded, SheetValue.Expanded),
    )
    var picks by remember { mutableStateOf(initial) }
    // SEL-05: two thumbs on one track. The state holds the values; the filters read them.
    val priceState = rememberRangeSliderState(
        startValue = initial.minPrice,
        endValue = initial.maxPrice,
        steps = 0,
        trackRange = PRICE_FLOOR..PRICE_CEILING,
    )
    val scope = rememberCoroutineScope()
    val draft = picks.copy(minPrice = priceState.startValue, maxPrice = priceState.endValue)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        modifier = Modifier.testTag("SHP-06-filter-sheet"),
    ) {
        LazyColumn(
            contentPadding = PaddingValues(start = 24.dp, end = 24.dp, top = 8.dp, bottom = 32.dp),
            verticalArrangement = Arrangement.spacedBy(20.dp),
            modifier = Modifier.navigationBarsPadding(),
        ) {
            // The header holds the apply button, so it shows at half height too.
            item {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(text = "Filters", style = MaterialTheme.typography.headlineSmall, modifier = Modifier.weight(1f))
                    TextButton(
                        onClick = {
                            picks = SearchFilters()
                            priceState.startValue = PRICE_FLOOR
                            priceState.endValue = PRICE_CEILING
                        },
                        modifier = Modifier.testTag("SHP-06-filter-reset"),
                    ) { Text(text = "Reset") }
                    Button(
                        onClick = { scope.launch { sheetState.hide() }.invokeOnCompletion { onApply(draft) } },
                        modifier = Modifier.testTag("SHP-06-filter-apply"),
                    ) {
                        Text(text = "Show ${resultCountFor(draft)}")
                    }
                }
            }
            item {
                Column {
                    Row {
                        Text(text = "Price", style = MaterialTheme.typography.titleMedium, modifier = Modifier.weight(1f))
                        Text(
                            text = "$${draft.minPrice.toInt()} to $${draft.maxPrice.toInt()}",
                            style = MaterialTheme.typography.bodyLarge,
                            modifier = Modifier.testTag("SHP-06-price-label"),
                        )
                    }
                    RangeSlider(
                        state = priceState,
                        onValueChange = { range ->
                            priceState.startValue = range.start
                            priceState.endValue = range.endInclusive
                        },
                        // The thumbs sit near the screen edges, where a drag would start the system
                        // back gesture and close the sheet. The slider opts out of that gesture.
                        modifier = Modifier
                            .systemGestureExclusion()
                            .testTag("SHP-06-price"),
                    )
                }
            }
            item {
                FilterGroup(title = "Size") {
                    val allSizes = ShopData.products.flatMap { it.sizes }.distinct()
                    allSizes.forEach { size ->
                        val selected = size in draft.sizes
                        FilterChip(
                            selected = selected,
                            onClick = { picks = picks.copy(sizes = if (selected) draft.sizes - size else draft.sizes + size) },
                            label = { Text(text = size) },
                            leadingIcon = if (selected) {
                                { Icon(painter = painterResource(Res.drawable.ic_check), contentDescription = null, modifier = Modifier.size(FilterChipDefaults.IconSize)) }
                            } else {
                                null
                            },
                            modifier = Modifier.testTag("SHP-06-size-$size"),
                        )
                    }
                }
            }
            item {
                FilterGroup(title = "Colour") {
                    ColorGroup.entries.forEach { group ->
                        ColorSwatch(
                            group = group,
                            selected = group in draft.colors,
                            onClick = {
                                picks = picks.copy(colors = if (group in draft.colors) draft.colors - group else draft.colors + group)
                            },
                        )
                    }
                }
            }
            item {
                Column {
                    SwitchRow(
                        title = "On sale only",
                        checked = draft.onSaleOnly,
                        onCheckedChange = { picks = picks.copy(onSaleOnly = it) },
                        tag = "SHP-06-sale",
                    )
                    HorizontalDivider()
                    SwitchRow(
                        title = "New in only",
                        checked = draft.newOnly,
                        onCheckedChange = { picks = picks.copy(newOnly = it) },
                        tag = "SHP-06-new",
                    )
                    HorizontalDivider()
                    // SEL-03: a disabled switch, as a real filter that is not offered yet.
                    SwitchRow(
                        title = "In stock near me",
                        subtitle = "Not available yet",
                        checked = false,
                        onCheckedChange = {},
                        enabled = false,
                        tag = "SHP-06-nearby",
                    )
                }
            }
        }
    }
}

@Composable
private fun FilterGroup(title: String, content: @Composable () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(text = title, style = MaterialTheme.typography.titleMedium)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            content()
        }
    }
}

/** A round colour swatch with a ring and a check when chosen. */
@Composable
private fun ColorSwatch(group: ColorGroup, selected: Boolean, onClick: () -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.padding(end = 4.dp)) {
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier
                .size(44.dp)
                .border(
                    width = if (selected) 2.dp else 1.dp,
                    color = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outlineVariant,
                    shape = CircleShape,
                )
                .padding(4.dp)
                .background(group.swatch, CircleShape)
                .clickable(role = Role.Checkbox, onClick = onClick)
                .semantics {
                    contentDescription = group.label
                    this.selected = selected
                }
                .testTag("SHP-06-color-${group.name.lowercase()}"),
        ) {
            if (selected) {
                val dark = group == ColorGroup.White || group == ColorGroup.Neutral || group == ColorGroup.Yellow || group == ColorGroup.Pink
                Icon(
                    painter = painterResource(Res.drawable.ic_check),
                    contentDescription = null,
                    tint = if (dark) Color(0xFF1B1B1B) else Color.White,
                    modifier = Modifier.size(20.dp),
                )
            }
        }
        Text(text = group.label, style = MaterialTheme.typography.labelSmall)
    }
}

@Composable
private fun SwitchRow(
    title: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
    tag: String,
    subtitle: String? = null,
    enabled: Boolean = true,
) {
    // The whole row toggles the switch, as a settings row does.
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .toggleable(value = checked, enabled = enabled, role = Role.Switch, onValueChange = onCheckedChange)
            .padding(vertical = 8.dp)
            .testTag(tag),
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = title,
                style = MaterialTheme.typography.bodyLarge,
                color = if (enabled) MaterialTheme.colorScheme.onSurface else MaterialTheme.colorScheme.onSurface.copy(alpha = 0.38f),
            )
            if (subtitle != null) {
                Text(text = subtitle, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
        Switch(
            checked = checked,
            onCheckedChange = null,
            enabled = enabled,
            // SEL-03: a thumb icon while on.
            thumbContent = if (checked) {
                { Icon(painter = painterResource(Res.drawable.ic_check), contentDescription = null, modifier = Modifier.size(SwitchDefaults.IconSize)) }
            } else {
                null
            },
        )
    }
}
