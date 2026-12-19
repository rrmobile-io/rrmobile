import SwiftUI

/// SHP-06: search with filters.
///
/// For a recorder: the system's search field with suggestions that change as the user types,
/// chips that come and go, a sheet with two heights, a slider with two thumbs, and typed
/// text that is not private.
struct SearchScreen: View {
    @Environment(ShopState.self) private var shop
    @Environment(ShopNavigator.self) private var navigator

    /// What is in the field, and what was searched for last.
    @State private var text = ""
    @State private var query = ""
    @State private var searching = false
    @State private var filters = SearchFilters()
    @State private var filterSheetShown = false

    private var results: [Product] {
        ShopData.products.filter { $0.matches(query: query) && filters.matches($0) }
    }

    var body: some View {
        let results = results
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(title(count: results.count))
                    .appFont(.titleLarge)
                    .accessibilityIdentifier("SHP-06-result-count")
                activeChips
                if results.isEmpty {
                    emptyState
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12, alignment: .top)], spacing: 20) {
                        ForEach(results) { product in
                            ProductCard(product: product, from: "search", tagPrefix: "SHP-06")
                                .transition(.scale(scale: 0.9).combined(with: .opacity))
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .animation(.easeInOut(duration: 0.25), value: results)
        }
        .background(Theme.background)
        .foregroundStyle(Theme.onSurface)
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $text, isPresented: $searching, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search the shop")
        .searchSuggestions { suggestions }
        .onSubmit(of: .search) { submit(text) }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    navigator.searchPath.append(.photoSearch)
                } label: {
                    Image(systemName: "camera")
                }
                .accessibilityLabel("Search by photo")
                .accessibilityIdentifier("SHP-06-photo")
                Button {
                    filterSheetShown = true
                } label: {
                    Image(systemName: "line.3.horizontal.decrease")
                        .overlay(alignment: .topTrailing) {
                            if filters.activeCount > 0 {
                                Text("\(filters.activeCount)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Theme.onAccent)
                                    .frame(minWidth: 16, minHeight: 16)
                                    .background(Theme.accent, in: Capsule())
                                    .offset(x: 8, y: -6)
                            }
                        }
                }
                .accessibilityLabel(filters.activeCount > 0 ? "Filters, \(filters.activeCount) on" : "Filters")
                .accessibilityIdentifier("SHP-06-filters")
            }
            SettingsToolbarButton()
        }
        .sheet(isPresented: $filterSheetShown) {
            FilterSheet(filters: $filters, query: query)
                .appEnvironment()
        }
        .onAppear(perform: takeRequests)
        .onChange(of: navigator.searchExpand) { takeRequests() }
        .accessibilityIdentifier("SHP-06-results")
        .screenName("shop/search")
    }

    /// Takes what other screens left for this one: a photo search's result, or a request
    /// from the home screen to open the search field.
    private func takeRequests() {
        if let found = shop.photoSearchQuery {
            shop.photoSearchQuery = nil
            query = found
        }
        if navigator.searchExpand {
            navigator.searchExpand = false
            searching = true
        }
    }

    /// Runs a search. The system empties the field when the search closes, so from then on
    /// the title and the first chip are what show the words.
    private func submit(_ words: String) {
        query = words.trimmingCharacters(in: .whitespaces)
        shop.recordSearch(query)
        searching = false
    }

    private func title(count: Int) -> String {
        let found = count == 1 ? "1 result" : "\(count) results"
        if query.isEmpty {
            return filters.activeCount == 0 ? "Everything in the shop" : found
        }
        return "\(found) for “\(query)”"
    }

    // MARK: Suggestions

    /// Shown under the search field while it is open (catalog row INP-12).
    @ViewBuilder private var suggestions: some View {
        if text.trimmingCharacters(in: .whitespaces).isEmpty {
            if !shop.recentSearches.isEmpty {
                Section("Recent searches") {
                    ForEach(shop.recentSearches, id: \.self) { recent in
                        HStack {
                            Button {
                                submit(recent)
                            } label: {
                                Label(recent, systemImage: "clock.arrow.circlepath")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Button {
                                shop.forgetSearch(recent)
                            } label: {
                                Image(systemName: "xmark")
                                    .foregroundStyle(Theme.onSurfaceVariant)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Forget “\(recent)”")
                        }
                    }
                }
            }
            Section("Popular right now") {
                ForEach(ShopAccount.popularSearches, id: \.self) { popular in
                    Button {
                        submit(popular)
                    } label: {
                        Label(popular, systemImage: "magnifyingglass")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        } else {
            let found = SearchSuggestions.matching(text)
            if found.isEmpty {
                Text("No suggestions. Press search to look anyway.")
                    .appFont(.bodyMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
            } else {
                ForEach(found, id: \.self) { suggestion in
                    HStack {
                        Button {
                            submit(suggestion)
                        } label: {
                            Label {
                                Text(bold(text, in: suggestion))
                            } icon: {
                                Image(systemName: "magnifyingglass")
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button {
                            text = suggestion + " "
                        } label: {
                            Image(systemName: "arrow.up.backward")
                                .foregroundStyle(Theme.onSurfaceVariant)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Put “\(suggestion)” in the search field")
                    }
                }
            }
        }
    }

    /// The suggestion with the typed part in bold.
    private func bold(_ typed: String, in suggestion: String) -> AttributedString {
        var styled = AttributedString(suggestion)
        let needle = typed.trimmingCharacters(in: .whitespaces)
        if let range = styled.range(of: needle, options: .caseInsensitive) {
            styled[range].font = .body.bold()
        }
        return styled
    }

    // MARK: Chips and the empty state

    private struct ActiveChip: Identifiable {
        let id: String
        let title: String
        let remove: () -> Void
    }

    private var chips: [ActiveChip] {
        var chips: [ActiveChip] = []
        if !query.isEmpty {
            chips.append(ActiveChip(id: "query", title: "“\(query)”") {
                query = ""
                text = ""
            })
        }
        if filters.priceIsSet {
            chips.append(ActiveChip(id: "price", title: filters.priceLabel) { filters.price = SearchFilters.priceBounds })
        }
        for size in SearchSuggestions.allSizes where filters.sizes.contains(size) {
            chips.append(ActiveChip(id: "size-\(size)", title: "Size \(size)") { filters.sizes.remove(size) })
        }
        for group in ColorGroup.allCases where filters.colors.contains(group) {
            chips.append(ActiveChip(id: "color-\(group.rawValue)", title: group.label) { filters.colors.remove(group) })
        }
        if filters.onSaleOnly {
            chips.append(ActiveChip(id: "sale", title: "On sale") { filters.onSaleOnly = false })
        }
        if filters.newOnly {
            chips.append(ActiveChip(id: "new", title: "New in") { filters.newOnly = false })
        }
        return chips
    }

    /// One chip per thing that narrows the search; tapping a chip takes it away.
    @ViewBuilder private var activeChips: some View {
        let chips = chips
        if !chips.isEmpty {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(chips) { chip in
                        Button(action: chip.remove) {
                            HStack(spacing: 6) {
                                Text(chip.title)
                                    .appFont(.labelLarge)
                                Image(systemName: "xmark")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 34)
                            .foregroundStyle(Theme.onSecondaryContainer)
                            .background(Theme.secondaryContainer, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(chip.title)")
                        .accessibilityIdentifier("SHP-06-chip-\(chip.id)")
                        .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("Nothing matches", systemImage: "magnifyingglass")
        } description: {
            Text("Try fewer words or fewer filters.")
        } actions: {
            Button("Clear search and filters") {
                filters = SearchFilters()
                query = ""
                text = ""
            }
            .buttonStyle(.bordered)
        }
        .padding(.vertical, 48)
        .accessibilityIdentifier("SHP-06-empty")
    }
}

/// The filters, in a sheet that opens at half height and can be pulled to full height
/// (catalog row OVL-02). It works on a copy: nothing changes until Show is tapped.
private struct FilterSheet: View {
    @Binding var filters: SearchFilters
    let query: String

    @Environment(\.dismiss) private var dismiss
    @State private var draft: SearchFilters

    init(filters: Binding<SearchFilters>, query: String) {
        _filters = filters
        self.query = query
        _draft = State(initialValue: filters.wrappedValue)
    }

    private var matchCount: Int {
        ShopData.products.filter { $0.matches(query: query) && draft.matches($0) }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    price
                    sizes
                    colors
                    toggles
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Theme.background)
            .foregroundStyle(Theme.onSurface)
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") { draft = SearchFilters() }
                        .accessibilityIdentifier("SHP-06-filter-reset")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Show \(matchCount)") {
                        filters = draft
                        dismiss()
                    }
                    .accessibilityIdentifier("SHP-06-filter-apply")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .accessibilityIdentifier("SHP-06-filter-sheet")
    }

    private var price: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Price")
                    .appFont(.titleMedium)
                Spacer()
                Text(draft.priceLabel)
                    .appFont(.bodyMedium)
                    .monospacedDigit()
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .accessibilityIdentifier("SHP-06-price-label")
            }
            RangeSlider(range: $draft.price, bounds: SearchFilters.priceBounds, step: 5) { "$\(Int($0))" }
                .accessibilityIdentifier("SHP-06-price")
        }
    }

    private var sizes: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Size")
                .appFont(.titleMedium)
            FlowLayout(spacing: 8) {
                ForEach(SearchSuggestions.allSizes, id: \.self) { size in
                    ShopChip(title: size, selected: draft.sizes.contains(size), showsCheck: true) {
                        if draft.sizes.remove(size) == nil {
                            draft.sizes.insert(size)
                        }
                    }
                    .accessibilityIdentifier("SHP-06-size-\(size)")
                }
            }
        }
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Colour")
                .appFont(.titleMedium)
            FlowLayout(spacing: 12) {
                ForEach(ColorGroup.allCases) { group in
                    let selected = draft.colors.contains(group)
                    Button {
                        if draft.colors.remove(group) == nil {
                            draft.colors.insert(group)
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Circle()
                                .fill(Color(hex: group.hex))
                                .padding(4)
                                .overlay {
                                    Circle().strokeBorder(selected ? Theme.primary : Theme.outlineVariant, lineWidth: selected ? 2 : 1)
                                }
                                .overlay {
                                    if selected {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(group.needsDarkCheck ? Color(hex: 0x1B1B1B) : .white)
                                    }
                                }
                                .frame(width: 44, height: 44)
                            Text(group.label)
                                .appFont(.labelSmall)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(group.label)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("SHP-06-color-\(group.rawValue)")
                }
            }
        }
    }

    private var toggles: some View {
        VStack(spacing: 0) {
            Toggle("On sale only", isOn: $draft.onSaleOnly)
                .padding(.vertical, 10)
                .accessibilityIdentifier("SHP-06-sale")
            Divider()
            Toggle("New in only", isOn: $draft.newOnly)
                .padding(.vertical, 10)
                .accessibilityIdentifier("SHP-06-new")
            Divider()
            Toggle(isOn: .constant(false)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("In stock near me")
                    Text("Not available yet")
                        .appFont(.bodySmall)
                        .foregroundStyle(Theme.onSurfaceVariant)
                }
            }
            .disabled(true)
            .padding(.vertical, 10)
            .accessibilityIdentifier("SHP-06-nearby")
        }
        .appFont(.bodyLarge)
        .tint(Theme.accent)
    }
}
