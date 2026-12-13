import SwiftUI

/// Catalog section SCR: lists, grids and everything that scrolls.
/// Rows SCR-01 to SCR-15 are shared with Android; SCR-51 to SCR-55 exist in SwiftUI only.
///
/// A sample that scrolls by itself sits in a `ScrollBox`, inside this page's own scrolling
/// column. A sample that needs the whole screen, such as a list under a navigation bar, is a
/// screen of its own in ListDemos.swift.
struct ListsSectionScreen: View {
    var body: some View {
        SectionPage(title: "Lists and scrolling", code: "SCR") {
            LongLists()
            RowChanges()
            NestedScrolling()
            LazyGrids()
            PlainScrollView()
            CollapsingTitle()
            Pagers()
            Carousel()
            PullToRefresh()
            SwipeActions()
            ScrollIndicators()
            BounceAndFling()
            ProgrammaticScroll()
            BothWays()
            ListStyles()
            SelectionAndEditMode()
            Trees()
            ScrollEffects()
            Tables()
        }
    }
}

// MARK: - SCR-01

private struct LongLists: View {
    var body: some View {
        Element(
            id: "SCR-01",
            title: "List, LazyVStack",
            note: "1,000 rows of four kinds, in sections of 50. Only the rows on screen exist."
        ) {
            VStack(spacing: 8) {
                DemoLink("1,000 rows in a List", id: "SCR-01-list")
                DemoLink("1,000 rows in a LazyVStack, with pinned headers", id: "SCR-01-lazy")
            }
        }
    }
}

// MARK: - SCR-02

private struct RowChanges: View {
    @State private var items = ["Linen shirt", "Wool coat", "Canvas tote", "Denim jacket"]
    @State private var next = 1
    @State private var editMode: EditMode = .inactive

    var body: some View {
        Element(id: "SCR-02", title: "Row changes") {
            Caption("Add, remove and reorder, each with an animation. Edit shows the handles of onMove and onDelete.")
            VStack(alignment: .leading, spacing: 8) {
                FlowLayout(spacing: 8) {
                    Button("Add") {
                        withAnimation {
                            items.insert("New item \(next)", at: 0)
                            next += 1
                        }
                    }
                    .accessibilityIdentifier("SCR-02-add")
                    Button("Remove the last") {
                        withAnimation {
                            _ = items.popLast()
                        }
                    }
                    .disabled(items.isEmpty)
                    .accessibilityIdentifier("SCR-02-remove")
                    Button("Shuffle") {
                        withAnimation {
                            items.shuffle()
                        }
                    }
                    .accessibilityIdentifier("SCR-02-shuffle")
                    EditButton()
                        .accessibilityIdentifier("SCR-02-edit")
                }
                .buttonStyle(.bordered)
                Embedded(height: 196) {
                    List {
                        ForEach(items, id: \.self) { item in
                            Text(item)
                        }
                        .onMove { from, to in
                            items.move(fromOffsets: from, toOffset: to)
                        }
                        .onDelete { offsets in
                            items.remove(atOffsets: offsets)
                        }
                    }
                    .accessibilityIdentifier("SCR-02-list")
                }
            }
            .environment(\.editMode, $editMode)
            Readout("\(items.count) rows")
        }
    }
}

// MARK: - SCR-03

private struct NestedScrolling: View {
    var body: some View {
        Element(
            id: "SCR-03",
            title: "A horizontal list in a vertical list",
            note: "This page scrolls up and down; each strip scrolls sideways."
        ) {
            Caption("ScrollView(.horizontal) with a LazyHStack")
            strip(of: Array(ShopData.products.prefix(12)))
                .accessibilityIdentifier("SCR-03-first")
            Caption("A second strip")
            strip(of: Array(ShopData.products.suffix(12)))
                .accessibilityIdentifier("SCR-03-second")
        }
    }

    private func strip(of products: [Product]) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 12) {
                ForEach(products) { product in
                    VStack(alignment: .leading, spacing: 6) {
                        ShopImage(url: product.photos[0])
                            .frame(width: 120, height: 120)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                        Text(product.name)
                            .appFont(.labelMedium)
                            .foregroundStyle(Theme.onSurface)
                            .lineLimit(1)
                    }
                    .frame(width: 120)
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}

// MARK: - SCR-04

private struct LazyGrids: View {
    var body: some View {
        Element(id: "SCR-04", title: "LazyVGrid, LazyHGrid") {
            Caption("LazyVGrid: three fixed columns of 64 points")
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(64), spacing: 8), count: 3), alignment: .leading, spacing: 8) {
                cells(6)
            }
            Caption("Three flexible columns")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                cells(6)
            }
            Caption("Adaptive columns of at least 56 points, and a header that spans the width")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 8)], spacing: 8) {
                Section {
                    cells(9)
                } header: {
                    Text("A cell as wide as the grid")
                        .appFont(.labelMedium)
                        .foregroundStyle(Theme.onAccentContainer)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(Theme.accentContainer, in: RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous))
                }
            }
            .accessibilityIdentifier("SCR-04-adaptive")
            Caption("LazyHGrid: two fixed rows that scroll sideways")
            ScrollView(.horizontal) {
                LazyHGrid(rows: [GridItem(.fixed(44), spacing: 8), GridItem(.fixed(44))], spacing: 8) {
                    ForEach(1...30, id: \.self) { number in
                        cell(number)
                            .frame(width: 64)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .frame(height: 96)
            .accessibilityIdentifier("SCR-04-horizontal")
        }
    }

    private func cells(_ count: Int) -> some View {
        ForEach(1...count, id: \.self) { number in
            cell(number)
        }
    }

    private func cell(_ number: Int) -> some View {
        Text("\(number)")
            .appFont(.labelMedium)
            .foregroundStyle(Theme.onSurface)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Theme.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous))
    }
}

// MARK: - SCR-06

private struct PlainScrollView: View {
    var body: some View {
        Element(id: "SCR-06", title: "ScrollView", note: "A VStack of 60 rows. It is not lazy: all 60 exist at once.") {
            ScrollBox(height: 220) {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(1...60, id: \.self) { number in
                            NumberedRow(number: number, text: "Line")
                            Divider()
                        }
                    }
                }
                .accessibilityIdentifier("SCR-06-scroll")
            }
        }
    }
}

// MARK: - SCR-07

private struct CollapsingTitle: View {
    var body: some View {
        Element(id: "SCR-07", title: "A large title that collapses") {
            DemoLink("A large title over a list", id: "SCR-07-title")
        }
    }
}

// MARK: - SCR-08

private struct Pagers: View {
    @State private var page = 0

    private let pages = ["New in", "Outerwear", "Knitwear", "Shoes"]

    var body: some View {
        Element(id: "SCR-08", title: "A pager") {
            Caption("TabView with the page style and its dots")
            ScrollBox(height: 170) {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        card(pages[index], index: index)
                            .padding(.horizontal, 12)
                            .padding(.top, 12)
                            .padding(.bottom, 44)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))
                .accessibilityIdentifier("SCR-08-pager")
            }
            Readout("page \(page + 1) of \(pages.count)")
            Caption("A scroll view with scrollTargetBehavior(.paging)")
            ScrollView(.horizontal) {
                LazyHStack(spacing: 0) {
                    ForEach(pages.indices, id: \.self) { index in
                        card(pages[index], index: index)
                            .padding(.horizontal, 4)
                            .containerRelativeFrame(.horizontal)
                    }
                }
            }
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
            .frame(height: 110)
            .accessibilityIdentifier("SCR-08-paging")
        }
    }

    private func card(_ title: String, index: Int) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .appFont(.titleLarge)
            Text("Page \(index + 1)")
                .appFont(.labelMedium)
        }
        .foregroundStyle(index.isMultiple(of: 2) ? Theme.onAccentContainer : Theme.onPrimary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            index.isMultiple(of: 2) ? Theme.accentContainer : Theme.primary,
            in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
        )
    }
}

// MARK: - SCR-09

private struct Carousel: View {
    var body: some View {
        Element(
            id: "SCR-09",
            title: "A carousel",
            note: "Each photo is 70% of the width (containerRelativeFrame), stops in line with the edge (viewAligned), and shrinks and fades as it leaves (scrollTransition)."
        ) {
            ScrollView(.horizontal) {
                LazyHStack(spacing: 12) {
                    ForEach(ShopData.products.prefix(10)) { product in
                        ShopImage(url: product.photos[0])
                            .containerRelativeFrame(.horizontal) { width, _ in
                                width * 0.7
                            }
                            .frame(height: 220)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                            .scrollTransition { content, phase in
                                content
                                    .scaleEffect(phase.isIdentity ? 1 : 0.86)
                                    .opacity(phase.isIdentity ? 1 : 0.5)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .frame(height: 220)
            .accessibilityIdentifier("SCR-09-carousel")
        }
    }
}

// MARK: - SCR-10

private struct PullToRefresh: View {
    var body: some View {
        Element(id: "SCR-10", title: "refreshable") {
            DemoLink("Pull to refresh", id: "SCR-10-refresh")
        }
    }
}

// MARK: - SCR-11

private struct SwipeActions: View {
    @State private var rows = SwipeActions.all
    @State private var last = "none"

    private static let all = ["Order RR-10482", "Order RR-10377", "Order RR-10251"]

    var body: some View {
        Element(id: "SCR-11", title: "swipeActions") {
            Caption("Swipe a row toward the leading edge for Archive and Delete; all the way deletes. Swipe the other way for Pin, which has no full swipe.")
            Embedded(height: 148) {
                List {
                    ForEach(rows, id: \.self) { row in
                        Text(row)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    rows.removeAll { $0 == row }
                                    last = "Delete \(row)"
                                }
                                // The page sets a tint, and a tint that is set wins over the
                                // red of the destructive role.
                                .tint(.red)
                                Button("Archive", systemImage: "archivebox") {
                                    last = "Archive \(row)"
                                }
                                .tint(.indigo)
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                Button("Pin", systemImage: "pin") {
                                    last = "Pin \(row)"
                                }
                                .tint(.orange)
                            }
                    }
                }
                .accessibilityIdentifier("SCR-11-list")
            }
            Readout("last action: \(last)")
            Button("Put the rows back") {
                withAnimation {
                    rows = SwipeActions.all
                }
            }
            .buttonStyle(.bordered)
            .padding(.top, 8)
            .accessibilityIdentifier("SCR-11-reset")
        }
    }
}

// MARK: - SCR-12

private struct ScrollIndicators: View {
    @State private var flashes = 0

    var body: some View {
        Element(id: "SCR-12", title: "Scroll indicators", note: "The system draws the indicator. Scroll each box to compare.") {
            HStack(alignment: .top, spacing: 8) {
                column("Shown") {
                    rows.scrollIndicators(.visible)
                }
                column("Hidden") {
                    rows.scrollIndicators(.hidden)
                }
                column("Flashed") {
                    rows.scrollIndicatorsFlash(trigger: flashes)
                }
            }
            Button("Flash the indicator of the third box") {
                flashes += 1
            }
            .buttonStyle(.bordered)
            .padding(.top, 8)
            .accessibilityIdentifier("SCR-12-flash")
        }
    }

    private var rows: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(1...30, id: \.self) { number in
                    Text("Row \(number)")
                        .appFont(.bodySmall)
                        .foregroundStyle(Theme.onSurface)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
            }
        }
    }

    private func column(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .appFont(.labelSmall)
                .foregroundStyle(Theme.onSurfaceVariant)
            ScrollBox(height: 130, content: content)
        }
    }
}

// MARK: - SCR-13

private struct BounceAndFling: View {
    @State private var phase = "idle"
    @State private var top: Int? = 1

    var body: some View {
        Element(id: "SCR-13", title: "Bounce and fling") {
            Caption("Three rows that fit, with the bounce based on size: a drag does not move them")
            ScrollBox(height: 132) {
                ScrollView {
                    threeRows
                }
                .scrollBounceBehavior(.basedOnSize)
                .accessibilityIdentifier("SCR-13-based-on-size")
            }
            Caption("The same three rows, with the bounce always on")
            ScrollBox(height: 132) {
                ScrollView {
                    threeRows
                }
                .scrollBounceBehavior(.always)
                .accessibilityIdentifier("SCR-13-always")
            }
            Caption("2,000 rows to fling through")
            ScrollBox(height: 220) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(1...2000, id: \.self) { number in
                            NumberedRow(number: number)
                                .id(number)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollPosition(id: $top, anchor: .top)
                .modifier(ScrollPhaseReader(phase: $phase))
                .accessibilityIdentifier("SCR-13-fling")
            }
            Readout("top row: \(top ?? 1) · phase: \(phase)")
        }
    }

    private var threeRows: some View {
        VStack(spacing: 0) {
            ForEach(1...3, id: \.self) { number in
                NumberedRow(number: number)
            }
        }
    }
}

/// Reports the phase of a scroll view: idle, tracking, interacting, decelerating or animating.
private struct ScrollPhaseReader: ViewModifier {
    @Binding var phase: String

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollPhaseChange { _, new in
                phase = String(describing: new)
            }
        } else {
            content.onAppear {
                phase = "needs iOS 18"
            }
        }
    }
}

// MARK: - SCR-14

private struct ProgrammaticScroll: View {
    @State private var top: Int? = 1

    var body: some View {
        Element(id: "SCR-14", title: "Programmatic scroll", note: "Each box holds 1,000 rows. No touch moves them: the buttons do.") {
            Caption("ScrollViewReader: scrollTo with the ID of a row")
            ScrollViewReader { proxy in
                HStack(spacing: 8) {
                    Button("Jump to row 500") {
                        proxy.scrollTo(500, anchor: .top)
                    }
                    .accessibilityIdentifier("SCR-14-reader-jump")
                    Button("Animate to row 1") {
                        withAnimation {
                            proxy.scrollTo(1, anchor: .top)
                        }
                    }
                    .accessibilityIdentifier("SCR-14-reader-top")
                }
                .buttonStyle(.bordered)
                ScrollBox(height: 170) {
                    ScrollView {
                        thousandRows
                    }
                    .accessibilityIdentifier("SCR-14-reader")
                }
            }
            Caption("scrollPosition(id:): the binding follows the top row, and setting it scrolls")
            HStack(spacing: 8) {
                Button("Go to row 250") {
                    withAnimation {
                        top = 250
                    }
                }
                .accessibilityIdentifier("SCR-14-id-jump")
                Button("Back to row 1") {
                    top = 1
                }
                .accessibilityIdentifier("SCR-14-id-top")
            }
            .buttonStyle(.bordered)
            ScrollBox(height: 170) {
                ScrollView {
                    thousandRows
                        .scrollTargetLayout()
                }
                .scrollPosition(id: $top, anchor: .top)
                .accessibilityIdentifier("SCR-14-id")
            }
            Readout("top row: \(top ?? 1)")
            Caption("ScrollPosition: scroll to an edge, a row or a point")
            if #available(iOS 18, *) {
                ScrollPositionSample()
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

private var thousandRows: some View {
    LazyVStack(spacing: 0) {
        ForEach(1...1000, id: \.self) { number in
            NumberedRow(number: number)
                .id(number)
        }
    }
}

@available(iOS 18, *)
private struct ScrollPositionSample: View {
    @State private var position = ScrollPosition(edge: .top)

    var body: some View {
        FlowLayout(spacing: 8) {
            Button("The bottom") {
                withAnimation {
                    position.scrollTo(edge: .bottom)
                }
            }
            .accessibilityIdentifier("SCR-14-position-bottom")
            Button("Row 500") {
                withAnimation {
                    position.scrollTo(id: 500, anchor: .top)
                }
            }
            .accessibilityIdentifier("SCR-14-position-row")
            Button("1,200 points down") {
                withAnimation {
                    position.scrollTo(y: 1200)
                }
            }
            .accessibilityIdentifier("SCR-14-position-point")
        }
        .buttonStyle(.bordered)
        ScrollBox(height: 170) {
            ScrollView {
                thousandRows
                    .scrollTargetLayout()
            }
            // The anchor here, not the one given to scrollTo(id:), decides where a row lands.
            .scrollPosition($position, anchor: .top)
            .accessibilityIdentifier("SCR-14-position")
        }
    }
}

// MARK: - SCR-15

private struct BothWays: View {
    var body: some View {
        Element(id: "SCR-15", title: "Scrolling both ways", note: "A grid of 30 rows and 12 columns in one scroll view.") {
            ScrollBox(height: 230) {
                ScrollView([.horizontal, .vertical]) {
                    Grid(horizontalSpacing: 4, verticalSpacing: 4) {
                        ForEach(1...30, id: \.self) { row in
                            GridRow {
                                ForEach(1...12, id: \.self) { column in
                                    Text("\(row) · \(column)")
                                        .appFont(.labelSmall)
                                        .foregroundStyle(Theme.onSurface)
                                        .frame(width: 64, height: 40)
                                        .background(
                                            (row + column).isMultiple(of: 2) ? Theme.surfaceContainerHighest : Theme.accentContainer,
                                            in: RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous)
                                        )
                                }
                            }
                        }
                    }
                    .padding(8)
                }
                .accessibilityIdentifier("SCR-15-scroll")
            }
        }
    }
}

// MARK: - SCR-51

private struct ListStyles: View {
    var body: some View {
        Element(id: "SCR-51", title: "listStyle") {
            DemoLink("The same rows in five list styles", id: "SCR-51-styles")
        }
    }
}

// MARK: - SCR-52

private struct SelectionAndEditMode: View {
    @State private var one: String?
    @State private var many: Set<String> = []
    @State private var editMode: EditMode = .inactive

    private let sizes = ["Small", "Medium", "Large"]
    private let colors = ["Ink", "Chalk", "Sand", "Rust (sold out)"]

    var body: some View {
        Element(id: "SCR-52", title: "Selection and edit mode") {
            Caption("One selected row: tap a row")
            Embedded(height: 148) {
                List(sizes, id: \.self, selection: $one) { size in
                    Text(size)
                }
                .accessibilityIdentifier("SCR-52-one")
            }
            Readout("selected: \(one ?? "none")")
            Caption("Many selected rows: EditButton turns edit mode on. The last row has selectionDisabled.")
            VStack(alignment: .leading, spacing: 8) {
                EditButton()
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("SCR-52-edit")
                Embedded(height: 196) {
                    List(colors, id: \.self, selection: $many) { color in
                        Text(color)
                            .selectionDisabled(color.hasSuffix("(sold out)"))
                    }
                    .accessibilityIdentifier("SCR-52-many")
                }
            }
            .environment(\.editMode, $editMode)
            Readout("selected: \(many.isEmpty ? "none" : many.sorted().joined(separator: ", "))")
        }
    }
}

// MARK: - SCR-53

private struct Trees: View {
    private struct Category: Identifiable {
        let name: String
        var children: [Category]?

        var id: String { name }
    }

    private let tree = [
        Category(name: "Clothing", children: [
            Category(name: "Outerwear", children: [Category(name: "Coats"), Category(name: "Jackets")]),
            Category(name: "Knitwear"),
            Category(name: "Shirts"),
        ]),
        Category(name: "Shoes", children: [Category(name: "Boots"), Category(name: "Sneakers")]),
        Category(name: "Gift cards"),
    ]

    var body: some View {
        Element(id: "SCR-53", title: "A tree in a list") {
            Caption("List with children: tap an arrow to open a row's own rows")
            Embedded(height: 148) {
                List(tree, children: \.children) { category in
                    Text(category.name)
                }
                .accessibilityIdentifier("SCR-53-tree")
            }
            Caption("The section index: letters along the trailing edge that jump to a section")
            if #available(iOS 26, *) {
                DemoLink("A list with a section index", id: "SCR-53-index")
            } else {
                NeedsNewerSystem(version: "26")
            }
        }
    }
}

// MARK: - SCR-54

private struct ScrollEffects: View {
    @State private var offset = 0

    var body: some View {
        Element(id: "SCR-54", title: "Effects tied to scrolling") {
            Caption("visualEffect: a row fades and shrinks as it nears the bottom edge of the box")
            ScrollBox(height: 230) {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(1...40, id: \.self) { number in
                            Text("Row \(number)")
                                .appFont(.bodyMedium)
                                .foregroundStyle(Theme.onSurface)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(Theme.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                                .visualEffect { content, proxy in
                                    let amount = ScrollEffects.amount(for: proxy)
                                    return content
                                        .opacity(0.25 + 0.75 * amount)
                                        .scaleEffect(0.86 + 0.14 * amount)
                                }
                        }
                    }
                    .padding(12)
                }
                .modifier(ScrollOffsetReader(offset: $offset))
                .accessibilityIdentifier("SCR-54-effect")
            }
            Caption("onScrollGeometryChange: how far the box above has scrolled")
            if #available(iOS 18, *) {
                Readout("offset: \(offset) pt")
            } else {
                NeedsNewerSystem(version: "18")
            }
            Caption("scrollClipDisabled: the shadows are not cut off at the scroll view's edge")
            ScrollView(.horizontal) {
                HStack(spacing: 16) {
                    ForEach(1...8, id: \.self) { number in
                        Text("Card \(number)")
                            .appFont(.labelLarge)
                            .foregroundStyle(Theme.onSurface)
                            .frame(width: 110, height: 64)
                            .background {
                                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                                    .fill(Theme.surfaceContainerLowest)
                                    .shadow(color: .black.opacity(0.25), radius: 8, y: 6)
                            }
                    }
                }
            }
            .scrollClipDisabled()
            .scrollIndicators(.hidden)
            .padding(.bottom, 16)
            .accessibilityIdentifier("SCR-54-clip")
            Caption("scrollEdgeEffectStyle: how the list fades or cuts under a bar")
            if #available(iOS 26, *) {
                DemoLink("The scroll edge effect", id: "SCR-54-edge")
            } else {
                NeedsNewerSystem(version: "26")
            }
        }
    }

    /// 1 for a row well inside the scroll view, falling to 0 as its top reaches the bottom edge.
    private nonisolated static func amount(for proxy: GeometryProxy) -> Double {
        guard let height = proxy.bounds(of: .scrollView)?.height else { return 1 }
        let top = proxy.frame(in: .scrollView).minY
        return max(0, min(1, (height - top) / 90))
    }
}

/// Reports how far a scroll view has scrolled, in whole points.
private struct ScrollOffsetReader: ViewModifier {
    @Binding var offset: Int

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollGeometryChange(for: Int.self) { geometry in
                Int(geometry.contentOffset.y + geometry.contentInsets.top)
            } action: { _, new in
                offset = new
            }
        } else {
            content
        }
    }
}

// MARK: - SCR-55

private struct Tables: View {
    private struct Stock: Identifiable {
        let name: String
        let size: String
        let count: Int

        var id: String { name + size }
    }

    @Environment(\.horizontalSizeClass) private var sizeClass

    private let stock = [
        Stock(name: "Linen shirt", size: "M", count: 14),
        Stock(name: "Linen shirt", size: "L", count: 3),
        Stock(name: "Wool coat", size: "M", count: 0),
        Stock(name: "Denim jacket", size: "S", count: 8),
        Stock(name: "Canvas tote", size: "One size", count: 41),
    ]

    var body: some View {
        Element(
            id: "SCR-55",
            title: "Table",
            note: "Three columns in a wide window. In a narrow one, such as an iPhone held upright, the table shows its first column only and no headers, so the first column also carries the other two values."
        ) {
            Embedded(height: 300) {
                Table(stock) {
                    TableColumn("Item") { item in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                            if sizeClass == .compact {
                                Text("\(item.size) · \(item.count) in stock")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    TableColumn("Size", value: \.size)
                    TableColumn("In stock") { item in
                        Text("\(item.count)")
                            .monospacedDigit()
                    }
                }
                .accessibilityIdentifier("SCR-55-table")
            }
            Readout("window: \(sizeClass == .compact ? "narrow" : "wide")")
        }
    }
}
