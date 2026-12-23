@file:Suppress("DEPRECATION") // INP-12 shows the deprecated TopSearchBar and DockedSearchBar on purpose.

package io.rrmobile.demo.kmp.catalog.input

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.text.input.setTextAndPlaceCursorAtEnd
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AppBarWithSearch
import androidx.compose.material3.DockedSearchBar
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExpandedDockedSearchBar
import androidx.compose.material3.ExpandedDockedSearchBarWithGap
import androidx.compose.material3.ExpandedFullScreenContainedSearchBar
import androidx.compose.material3.ExpandedFullScreenSearchBar
import androidx.compose.material3.ExposedDropdownMenu
import androidx.compose.material3.ExposedDropdownMenuAnchorType
import androidx.compose.material3.ExposedDropdownMenuBox
import androidx.compose.material3.ExposedDropdownMenuDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SearchBar
import androidx.compose.material3.SearchBarColors
import androidx.compose.material3.SearchBarDefaults
import androidx.compose.material3.SearchBarState
import androidx.compose.material3.SearchBarValue
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.material3.TopSearchBar
import androidx.compose.material3.rememberContainedSearchBarState
import androidx.compose.material3.rememberSearchBarState
import androidx.compose.material3.rememberSearchBarWithGapState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import kotlinx.coroutines.launch

private val SearchSuggestions = listOf(
    "Linen shirt",
    "Linen dress",
    "Leather tote",
    "Rain jacket",
    "Round sunglasses",
    "Gold hoop earrings",
)

/** Which collapsed bar a search demo shows. */
private enum class BarKind { SearchBar, AppBarWithSearch, TopSearchBar }

/** Which container a search demo expands into. */
private enum class ResultsKind { FullScreen, FullScreenContained, Docked, DockedWithGap }

@Composable
internal fun CollapsedSearchBars() {
    Element(
        id = "INP-12",
        title = "SearchBar, DockedSearchBar, TopSearchBar, AppBarWithSearch",
        note = "The collapsed bars. Tap one to expand it; the expanded forms are INP-13.",
    ) {
        Caption(text = "SearchBar with a query and icons")
        SearchDemo(bar = BarKind.SearchBar, results = ResultsKind.FullScreen, tag = "INP-12-search-bar", initialQuery = "linen")

        Caption(text = "AppBarWithSearch (experimental): a bar with a menu button and an action")
        SearchDemo(bar = BarKind.AppBarWithSearch, results = ResultsKind.FullScreenContained, tag = "INP-12-app-bar")

        Caption(text = "TopSearchBar (deprecated; renamed to AppBarWithSearch)")
        SearchDemo(bar = BarKind.TopSearchBar, results = ResultsKind.FullScreen, tag = "INP-12-top-bar")

        Caption(text = "DockedSearchBar (deprecated): its results open inside the layout")
        LegacyDockedSearchBar()
    }
}

@Composable
internal fun ExpandedSearchBars() {
    Element(
        id = "INP-13",
        title = "Expanded search bars",
        note = "Tap a bar to expand it. Each one opens in its own window: " +
            "the docked ones in a popup, the full-screen ones in a dialog.",
    ) {
        // The docked bars come first: their results drop down from the bar, so they need the
        // rows after them as room to scroll the bar up (see SearchDemo).
        Caption(text = "ExpandedDockedSearchBar")
        SearchDemo(bar = BarKind.SearchBar, results = ResultsKind.Docked, tag = "INP-13-docked")

        Caption(text = "ExpandedDockedSearchBarWithGap")
        SearchDemo(bar = BarKind.SearchBar, results = ResultsKind.DockedWithGap, tag = "INP-13-docked-gap")

        Caption(text = "ExpandedFullScreenSearchBar")
        SearchDemo(bar = BarKind.SearchBar, results = ResultsKind.FullScreen, tag = "INP-13-full-screen")

        Caption(text = "ExpandedFullScreenContainedSearchBar")
        SearchDemo(bar = BarKind.SearchBar, results = ResultsKind.FullScreenContained, tag = "INP-13-contained")
    }
}

/**
 * One collapsed bar and the container it expands into. Both draw the same input field, and
 * one SearchBarState drives both.
 */
@Composable
private fun SearchDemo(
    bar: BarKind,
    results: ResultsKind,
    tag: String,
    initialQuery: String = "",
) {
    val textFieldState = rememberTextFieldState(initialText = initialQuery)
    // Each container animates in its own way, so each has its own kind of state.
    val searchBarState = when (results) {
        ResultsKind.FullScreenContained -> rememberContainedSearchBarState()
        ResultsKind.DockedWithGap -> rememberSearchBarWithGapState()
        else -> rememberSearchBarState()
    }
    val scope = rememberCoroutineScope()
    val colors = if (results == ResultsKind.FullScreenContained) {
        SearchBarDefaults.containedColors(state = searchBarState)
    } else {
        SearchBarDefaults.colors()
    }
    val collapse: () -> Unit = { scope.launch { searchBarState.animateToCollapsed() } }

    val inputField = @Composable {
        SearchBarDefaults.InputField(
            textFieldState = textFieldState,
            searchBarState = searchBarState,
            onSearch = { collapse() },
            modifier = Modifier.testTag(tag),
            placeholder = { Text(text = "Search") },
            leadingIcon = {
                if (searchBarState.currentValue == SearchBarValue.Expanded) {
                    IconButton(onClick = collapse) {
                        Icon(painter = painterResource(Res.drawable.ic_arrow_back), contentDescription = "Close search")
                    }
                } else {
                    Icon(painter = painterResource(Res.drawable.ic_search), contentDescription = null)
                }
            },
            trailingIcon = {
                if (textFieldState.text.isNotEmpty()) {
                    IconButton(onClick = { textFieldState.setTextAndPlaceCursorAtEnd("") }) {
                        Icon(painter = painterResource(Res.drawable.ic_close), contentDescription = "Clear")
                    }
                }
            },
            colors = colors.inputFieldColors,
        )
    }

    // A docked container drops down from its bar, in a popup that the page does not move. When
    // the bar is low on the screen the keyboard would cover the results, so the page scrolls
    // the bar towards the top when it expands. The plain docked popup follows its bar, so that
    // one scrolls again once the keyboard has opened. The popup with a gap only follows its bar
    // while it is opening, so that one scrolls once.
    val roomForResults = remember { BringIntoViewRequester() }
    if (results == ResultsKind.Docked || results == ResultsKind.DockedWithGap) {
        val density = LocalDensity.current
        val keyboard = if (results == ResultsKind.Docked) WindowInsets.ime.getBottom(density) else 0
        val windowHeight = LocalWindowInfo.current.containerSize.height
        val expanding = searchBarState.targetValue == SearchBarValue.Expanded
        LaunchedEffect(expanding, keyboard) {
            if (expanding) {
                // Most of a screen: the bar ends up near the top, whatever the keyboard's height.
                val wanted = with(density) { (windowHeight - 200.dp.toPx()).coerceAtLeast(176.dp.toPx()) }
                roomForResults.bringIntoView(Rect(left = 0f, top = 0f, right = 1f, bottom = wanted))
            }
        }
    }

    Box(modifier = Modifier.bringIntoViewRequester(roomForResults)) {
        CollapsedBar(bar = bar, searchBarState = searchBarState, inputField = inputField, colors = colors)
    }

    val suggestions: @Composable ColumnScope.() -> Unit = {
        SuggestionList(
            query = textFieldState.text.toString(),
            tag = tag,
            onPick = { suggestion ->
                textFieldState.setTextAndPlaceCursorAtEnd(suggestion)
                collapse()
            },
        )
    }
    ExpandedResults(results = results, searchBarState = searchBarState, inputField = inputField, colors = colors, suggestions = suggestions)
}

@Composable
private fun CollapsedBar(
    bar: BarKind,
    searchBarState: SearchBarState,
    inputField: @Composable () -> Unit,
    colors: SearchBarColors,
) {
    when (bar) {
        BarKind.SearchBar -> SearchBar(state = searchBarState, inputField = inputField, colors = colors)
        // The two app bars normally sit under the status bar. Here they are rows in a list,
        // so they must not add room for it.
        BarKind.AppBarWithSearch -> AppBarWithSearch(
            state = searchBarState,
            inputField = inputField,
            navigationIcon = {
                IconButton(onClick = {}) {
                    Icon(painter = painterResource(Res.drawable.ic_menu), contentDescription = "Menu")
                }
            },
            actions = {
                IconButton(onClick = {}) {
                    Icon(painter = painterResource(Res.drawable.ic_person), contentDescription = "Account")
                }
            },
            colors = SearchBarDefaults.appBarWithSearchColors(
                searchBarColors = colors,
                appBarContainerColor = Color.Transparent,
            ),
            windowInsets = WindowInsets(),
        )
        BarKind.TopSearchBar -> TopSearchBar(
            state = searchBarState,
            inputField = inputField,
            colors = colors,
            windowInsets = WindowInsets(),
        )
    }
}

@Composable
private fun ExpandedResults(
    results: ResultsKind,
    searchBarState: SearchBarState,
    inputField: @Composable () -> Unit,
    colors: SearchBarColors,
    suggestions: @Composable ColumnScope.() -> Unit,
) {
    when (results) {
        ResultsKind.FullScreen ->
            ExpandedFullScreenSearchBar(state = searchBarState, inputField = inputField, colors = colors, content = suggestions)
        ResultsKind.FullScreenContained ->
            ExpandedFullScreenContainedSearchBar(state = searchBarState, inputField = inputField, colors = colors, content = suggestions)
        ResultsKind.Docked ->
            ExpandedDockedSearchBar(state = searchBarState, inputField = inputField, content = suggestions)
        ResultsKind.DockedWithGap ->
            ExpandedDockedSearchBarWithGap(state = searchBarState, inputField = inputField, content = suggestions)
    }
}

@Composable
private fun SuggestionList(query: String, tag: String, onPick: (String) -> Unit) {
    val matches = SearchSuggestions.filter { it.contains(query.trim(), ignoreCase = true) }
    Column(modifier = Modifier.verticalScroll(rememberScrollState())) {
        if (matches.isEmpty()) {
            ListItem(colors = ListItemDefaults.colors(containerColor = Color.Transparent)) {
                Text(text = "No suggestions for “$query”")
            }
        }
        matches.forEachIndexed { index, suggestion ->
            ListItem(
                onClick = { onPick(suggestion) },
                modifier = Modifier.testTag("$tag-suggestion-$index"),
                leadingContent = { Icon(painter = painterResource(Res.drawable.ic_search), contentDescription = null) },
                colors = ListItemDefaults.colors(containerColor = Color.Transparent),
            ) {
                Text(text = suggestion)
            }
        }
    }
}

/** The old DockedSearchBar takes "expanded" as a value and shows its results in place. */
@Composable
private fun LegacyDockedSearchBar() {
    val textFieldState = rememberTextFieldState()
    var expanded by rememberSaveable { mutableStateOf(false) }
    DockedSearchBar(
        inputField = {
            SearchBarDefaults.InputField(
                state = textFieldState,
                onSearch = { expanded = false },
                expanded = expanded,
                onExpandedChange = { expanded = it },
                modifier = Modifier.testTag("INP-12-docked"),
                placeholder = { Text(text = "Search") },
                leadingIcon = {
                    if (expanded) {
                        IconButton(onClick = { expanded = false }) {
                            Icon(painter = painterResource(Res.drawable.ic_arrow_back), contentDescription = "Close search")
                        }
                    } else {
                        Icon(painter = painterResource(Res.drawable.ic_search), contentDescription = null)
                    }
                },
            )
        },
        expanded = expanded,
        onExpandedChange = { expanded = it },
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(modifier = Modifier.heightIn(max = 220.dp)) {
            SuggestionList(
                query = textFieldState.text.toString(),
                tag = "INP-12-docked",
                onPick = { suggestion ->
                    textFieldState.setTextAndPlaceCursorAtEnd(suggestion)
                    expanded = false
                },
            )
        }
    }
}

private val Countries = listOf("Canada", "France", "Japan", "Mexico", "Norway", "United States")

@Composable
internal fun ExposedDropdowns() {
    Element(
        id = "INP-14",
        title = "ExposedDropdownMenuBox, ExposedDropdownMenu",
        note = "A field tied to a menu. The menu is drawn in its own popup window.",
    ) {
        Caption(text = "Read-only: tap to choose")
        var sizeExpanded by rememberSaveable { mutableStateOf(false) }
        val sizeState = rememberTextFieldState(initialText = "Medium")
        ExposedDropdownMenuBox(expanded = sizeExpanded, onExpandedChange = { sizeExpanded = it }) {
            TextField(
                state = sizeState,
                modifier = Modifier
                    .fillMaxWidth()
                    .menuAnchor(ExposedDropdownMenuAnchorType.PrimaryNotEditable)
                    .testTag("INP-14-read-only"),
                readOnly = true,
                lineLimits = TextFieldLineLimits.SingleLine,
                label = { Text(text = "Size") },
                trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded = sizeExpanded) },
                colors = ExposedDropdownMenuDefaults.textFieldColors(),
            )
            ExposedDropdownMenu(expanded = sizeExpanded, onDismissRequest = { sizeExpanded = false }) {
                listOf("Small", "Medium", "Large", "Extra large").forEach { option ->
                    DropdownMenuItem(
                        text = { Text(text = option) },
                        onClick = {
                            sizeState.setTextAndPlaceCursorAtEnd(option)
                            sizeExpanded = false
                        },
                        modifier = Modifier.testTag("INP-14-size-${option.lowercase().replace(' ', '-')}"),
                        contentPadding = ExposedDropdownMenuDefaults.ItemContentPadding,
                    )
                }
            }
        }

        Caption(text = "Editable: type to filter the choices")
        var allowExpanded by rememberSaveable { mutableStateOf(false) }
        val countryState = rememberTextFieldState()
        val matches = Countries.filter { it.contains(countryState.text.trim(), ignoreCase = true) }
        val countryExpanded = allowExpanded && matches.isNotEmpty()
        ExposedDropdownMenuBox(expanded = countryExpanded, onExpandedChange = { allowExpanded = it }) {
            OutlinedTextField(
                state = countryState,
                modifier = Modifier
                    .fillMaxWidth()
                    .menuAnchor(ExposedDropdownMenuAnchorType.PrimaryEditable)
                    .testTag("INP-14-editable"),
                lineLimits = TextFieldLineLimits.SingleLine,
                label = { Text(text = "Country") },
                trailingIcon = {
                    ExposedDropdownMenuDefaults.TrailingIcon(
                        expanded = countryExpanded,
                        modifier = Modifier.menuAnchor(ExposedDropdownMenuAnchorType.SecondaryEditable),
                    )
                },
                colors = ExposedDropdownMenuDefaults.outlinedTextFieldColors(),
            )
            ExposedDropdownMenu(
                expanded = countryExpanded,
                onDismissRequest = { allowExpanded = false },
                modifier = Modifier.heightIn(max = 240.dp),
            ) {
                matches.forEach { option ->
                    DropdownMenuItem(
                        text = { Text(text = option) },
                        onClick = {
                            countryState.setTextAndPlaceCursorAtEnd(option)
                            allowExpanded = false
                        },
                        modifier = Modifier.testTag("INP-14-country-${option.lowercase().replace(' ', '-')}"),
                        contentPadding = ExposedDropdownMenuDefaults.ItemContentPadding,
                    )
                }
            }
        }
    }
}
