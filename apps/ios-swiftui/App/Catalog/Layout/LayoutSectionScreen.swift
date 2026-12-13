import SwiftUI

/// Catalog section LAY: the containers and modifiers that decide where a view is and how big.
/// Rows LAY-01 to LAY-14 are shared with Android; LAY-51 exists in SwiftUI only.
struct LayoutSectionScreen: View {
    var body: some View {
        SectionPage(title: "Layout", code: "LAY") {
            Stacking()
            SizeDependent()
            Stacks()
            Grids()
            Spacers()
            CustomLayouts()
            SizeModifiers()
            PositionModifiers()
            HiddenViews()
            SafeArea()
            LayoutDirections()
            CustomContainers()
        }
    }
}

// MARK: - LAY-01

private struct Stacking: View {
    private let alignments: [Alignment] = [.topLeading, .center, .bottomTrailing]

    var body: some View {
        Element(id: "LAY-01", title: "ZStack, overlay, background") {
            Caption("ZStack: three children drawn in order, aligned top leading, center and bottom trailing")
            HStack(spacing: 12) {
                ForEach(alignments.indices, id: \.self) { index in
                    ZStack(alignment: alignments[index]) {
                        square(88, Theme.surfaceContainerHighest)
                        square(60, Theme.accentContainer)
                        square(32, Theme.primary)
                    }
                }
            }
            Caption("Children that share pixels: each is half see-through")
            ZStack {
                Circle().fill(Theme.accent.opacity(0.5)).frame(width: 64, height: 64).offset(x: -24)
                Circle().fill(Theme.primary.opacity(0.5)).frame(width: 64, height: 64)
                Circle().fill(Color.blue.opacity(0.5)).frame(width: 64, height: 64).offset(x: 24)
            }
            .frame(width: 112, height: 64)
            Caption("overlay: a dot drawn above a box, on its top trailing corner")
            Block("Saved items")
                .overlay(alignment: .topTrailing) {
                    Circle()
                        .fill(Theme.accent)
                        .frame(width: 14, height: 14)
                        .offset(x: 5, y: -5)
                }
                .padding(.top, 4)
            Caption("background: a gradient drawn below a text, at the text's size")
            Text("Text on a gradient")
                .appFont(.labelLarge)
                .foregroundStyle(Theme.onAccent)
                .padding(12)
                .background {
                    LinearGradient(colors: [Theme.accent, Theme.primary], startPoint: .leading, endPoint: .trailing)
                }
        }
    }

    private func square(_ side: CGFloat, _ color: Color) -> some View {
        RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous)
            .fill(color)
            .frame(width: side, height: side)
    }
}

// MARK: - LAY-02

private struct SizeDependent: View {
    @State private var width = 300.0

    var body: some View {
        Element(id: "LAY-02", title: "GeometryReader, ViewThatFits") {
            Caption("GeometryReader: the sample reads its own width and draws a bar half as wide")
            GeometryReader { proxy in
                VStack(alignment: .leading, spacing: 6) {
                    Readout("width: \(Int(proxy.size.width)) pt")
                    Capsule()
                        .fill(Theme.accent)
                        .frame(width: proxy.size.width / 2, height: 8)
                }
            }
            .frame(height: 40)
            .accessibilityIdentifier("LAY-02-geometry")
            Caption("ViewThatFits: the first of three versions that fits the width the slider gives")
            Slider(value: $width, in: 40...320)
                .accessibilityIdentifier("LAY-02-width")
            ViewThatFits(in: .horizontal) {
                Label("Free delivery on orders over $100", systemImage: "shippingbox")
                    .lineLimit(1)
                    .fixedSize()
                Label("Free delivery", systemImage: "shippingbox")
                    .lineLimit(1)
                    .fixedSize()
                Image(systemName: "shippingbox")
            }
            .appFont(.bodyMedium)
            .foregroundStyle(Theme.onSurface)
            .frame(width: width, height: 36, alignment: .leading)
            .outlined()
            .accessibilityIdentifier("LAY-02-fits")
            Readout("offered: \(Int(width)) pt")
        }
    }
}

// MARK: - LAY-03

private struct Stacks: View {
    private let rowAlignments: [(String, VerticalAlignment)] = [
        ("top", .top), ("center", .center), ("bottom", .bottom), ("baseline", .firstTextBaseline),
    ]
    private let columnAlignments: [(String, HorizontalAlignment)] = [
        ("leading", .leading), ("center", .center), ("trailing", .trailing),
    ]

    var body: some View {
        Element(id: "LAY-03", title: "VStack, HStack") {
            Caption("HStack with a spacing of 0, 8 and 24")
            VStack(alignment: .leading, spacing: 8) {
                ForEach([0, 8, 24], id: \.self) { spacing in
                    HStack(spacing: CGFloat(spacing)) {
                        Block("A")
                        Block("B", tone: .accent)
                        Block("C", tone: .strong)
                    }
                }
            }
            Caption("HStack alignment: top, center, bottom and first text baseline")
            HStack(alignment: .top, spacing: 12) {
                ForEach(rowAlignments, id: \.0) { name, alignment in
                    VStack(spacing: 4) {
                        HStack(alignment: alignment, spacing: 4) {
                            Text("Ag").font(.title)
                            Text("ag").font(.caption)
                            Rectangle().fill(Theme.accent).frame(width: 8, height: 20)
                        }
                        .foregroundStyle(Theme.onSurface)
                        .outlined()
                        Text(name).appFont(.labelSmall).foregroundStyle(Theme.onSurfaceVariant)
                    }
                }
            }
            Caption("VStack alignment: leading, center and trailing")
            HStack(alignment: .top, spacing: 12) {
                ForEach(columnAlignments, id: \.0) { name, alignment in
                    VStack(alignment: alignment, spacing: 4) {
                        Block(name)
                        Block("B", tone: .accent)
                    }
                    .outlined()
                }
            }
            Caption("Spacer: the two ends are pushed apart")
            HStack {
                Block("Start")
                Spacer()
                Block("End", tone: .accent)
            }
            .stage()
            Caption("layoutPriority: the price keeps its width and the name gives way")
            HStack {
                Text("A product name that is too long for the space it has")
                    .lineLimit(1)
                Text("$129.00")
                    .monospacedDigit()
                    .layoutPriority(1)
            }
            .appFont(.bodyMedium)
            .foregroundStyle(Theme.onSurface)
        }
    }
}

// MARK: - LAY-07

private struct Grids: View {
    private let sizes: [(String, Int, Int)] = [("S", 92, 68), ("M", 100, 70), ("L", 108, 72)]

    var body: some View {
        Element(id: "LAY-07", title: "Grid, GridRow") {
            Caption("Rows and columns; numbers aligned to the trailing edge of their column")
            Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 8) {
                GridRow {
                    Text("Size")
                    Text("Chest").gridColumnAlignment(.trailing)
                    Text("Length").gridColumnAlignment(.trailing)
                }
                .appFont(.labelLarge)
                Divider()
                    .gridCellUnsizedAxes(.horizontal)
                ForEach(sizes, id: \.0) { size, chest, length in
                    GridRow {
                        Text(size)
                        Text("\(chest) cm").monospacedDigit()
                        Text("\(length) cm").monospacedDigit()
                    }
                }
                GridRow {
                    Text("gridCellColumns: this cell spans all three columns")
                        .gridCellColumns(3)
                        .foregroundStyle(Theme.onSurfaceVariant)
                }
                GridRow {
                    Text("XL")
                    Circle()
                        .fill(Theme.accent)
                        .frame(width: 10, height: 10)
                        .gridCellAnchor(.center)
                    Text("sold out")
                        .gridCellAnchor(.leading)
                }
            }
            .appFont(.bodyMedium)
            .foregroundStyle(Theme.onSurface)
            .padding(12)
            .outlined()
            .accessibilityIdentifier("LAY-07-grid")
            Caption("The line has gridCellUnsizedAxes: without it the grid would be as wide as the screen. In the last row gridCellAnchor centers the dot and moves the text to the leading edge.")
        }
    }
}

// MARK: - LAY-08

private struct Spacers: View {
    var body: some View {
        Element(id: "LAY-08", title: "Spacer, EmptyView") {
            Caption("Spacer: takes all the space between two blocks")
            HStack(spacing: 0) {
                Block("A")
                Spacer()
                Block("B", tone: .accent)
            }
            .stage()
            Caption("Spacer with a fixed width of 40 points")
            HStack(spacing: 0) {
                Block("A")
                Spacer()
                    .frame(width: 40)
                    .accessibilityIdentifier("LAY-08-spacer")
                Block("B", tone: .accent)
            }
            .stage()
            Caption("EmptyView: draws nothing and takes no space")
            HStack(spacing: 0) {
                Block("A")
                EmptyView()
                Block("B", tone: .accent)
            }
            .stage()
            Caption("Color.clear with a frame: draws nothing and takes 40 points")
            HStack(spacing: 0) {
                Block("A")
                Color.clear
                    .frame(width: 40, height: 1)
                    .accessibilityIdentifier("LAY-08-clear")
                Block("B", tone: .accent)
            }
            .stage()
        }
    }
}

// MARK: - LAY-09

private struct CustomLayouts: View {
    @State private var vertical = false

    private let tags = ["Linen", "Merino wool", "Cotton", "Denim", "Cashmere", "Silk", "Corduroy", "Leather", "Hemp"]

    var body: some View {
        let layout = vertical
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))

        Element(id: "LAY-09", title: "The Layout protocol") {
            Caption("A hand-written flow layout: a new row starts when one is full")
            FlowLayout(spacing: 8) {
                ForEach(tags, id: \.self) { tag in
                    Block(tag)
                }
            }
            .accessibilityIdentifier("LAY-09-flow")
            Caption("A hand-written layout that puts its children on a circle")
            RadialLayout {
                ForEach(1...8, id: \.self) { number in
                    Text("\(number)")
                        .appFont(.labelMedium)
                        .foregroundStyle(Theme.onPrimary)
                        .frame(width: 28, height: 28)
                        .background(Theme.primary, in: Circle())
                }
            }
            .frame(width: 150, height: 150)
            .accessibilityIdentifier("LAY-09-radial")
            Caption("AnyLayout: the same three blocks move from a row to a column")
            layout {
                Block("A")
                Block("B", tone: .accent)
                Block("C", tone: .strong)
            }
            .accessibilityIdentifier("LAY-09-any")
            Button(vertical ? "Lay out as a row" : "Lay out as a column") {
                withAnimation(.snappy) {
                    vertical.toggle()
                }
            }
            .buttonStyle(.bordered)
            .padding(.top, 8)
            .accessibilityIdentifier("LAY-09-switch")
        }
    }
}

/// Puts its children at equal steps on a circle, starting at the top.
nonisolated struct RadialLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let side = min(proposal.width ?? 150, proposal.height ?? 150)
        return CGSize(width: side, height: side)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let radius = min(bounds.width, bounds.height) / 2 - 16
        for (index, subview) in subviews.enumerated() {
            let angle = Double(index) / Double(subviews.count) * 2 * .pi - .pi / 2
            let point = CGPoint(
                x: bounds.midX + radius * cos(angle),
                y: bounds.midY + radius * sin(angle)
            )
            subview.place(at: point, anchor: .center, proposal: .unspecified)
        }
    }
}

// MARK: - LAY-10

private struct SizeModifiers: View {
    var body: some View {
        Element(id: "LAY-10", title: "Size modifiers") {
            Caption("frame with a fixed size: 120 by 44")
            Text("120 × 44")
                .sample()
                .frame(width: 120, height: 44)
                .background(Theme.surfaceContainerHighest)
            Caption("frame with limits: at least 80 points wide, at most 200")
            VStack(alignment: .leading, spacing: 6) {
                Text("Hi")
                    .sample()
                    .padding(.vertical, 6)
                    .frame(minWidth: 80, maxWidth: 200)
                    .background(Theme.surfaceContainerHighest)
                    .fixedSize()
                Text("A much longer label that would be wider than 200 points")
                    .sample()
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(minWidth: 80, maxWidth: 200)
                    .background(Theme.accentContainer)
            }
            Caption("An ideal size of 140 by 32, taken because of fixedSize")
            Theme.primary
                .frame(idealWidth: 140, idealHeight: 32)
                .fixedSize()
            Caption("fixedSize on a text: it keeps one line and runs past its 160-point frame")
            Text("This sentence does not wrap or shrink.")
                .sample()
                .fixedSize()
                .frame(width: 160, alignment: .leading)
                .outlined()
            Caption("aspectRatio: 16 to 9 fitted into 140 points, and the same shape filling a square")
            HStack(spacing: 12) {
                gradient
                    .aspectRatio(16 / 9, contentMode: .fit)
                    .frame(width: 140)
                gradient
                    .aspectRatio(16 / 9, contentMode: .fill)
                    .frame(width: 79, height: 79)
                    .clipped()
                    .outlined()
            }
            Caption("containerRelativeFrame: each card is a third of the scroll view's width")
            ScrollView(.horizontal) {
                LazyHStack(spacing: 8) {
                    ForEach(1...9, id: \.self) { number in
                        Text("\(number)")
                            .sample()
                            .frame(height: 44)
                            .containerRelativeFrame(.horizontal, count: 3, spacing: 8)
                            .background(Theme.surfaceContainerHighest, in: RoundedRectangle(cornerRadius: Radius.extraSmall))
                    }
                }
            }
            .scrollIndicators(.hidden)
            .frame(height: 44)
            .accessibilityIdentifier("LAY-10-relative")
        }
    }

    private var gradient: some View {
        LinearGradient(colors: [Theme.accent, Theme.primary], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

private extension Text {
    /// The text of a sample in the size rows.
    func sample() -> some View {
        appFont(.bodyMedium)
            .foregroundStyle(Theme.onSurface)
    }
}

// MARK: - LAY-11

private struct PositionModifiers: View {
    var body: some View {
        Element(id: "LAY-11", title: "Position modifiers") {
            Caption("padding: 16 on all edges, 24 on the leading edge, and a negative value")
            HStack(spacing: 16) {
                Block("16").padding(16).outlined()
                Block("leading").padding(.leading, 24).outlined()
                Block("-6").padding(-6).outlined()
            }
            Caption("offset: drawn 20 points along and 10 down. The dashed frame is where layout has it.")
            Block("offset", tone: .accent)
                .offset(x: 20, y: 10)
                .outlined()
                .padding(.bottom, 12)
                .accessibilityIdentifier("LAY-11-offset")
            Caption("position: the block's center is put at x 90, y 28 of the band")
            Block("position", tone: .accent)
                .position(x: 90, y: 28)
                .frame(height: 72)
                .frame(maxWidth: .infinity)
                .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                .accessibilityIdentifier("LAY-11-position")
            Caption("zIndex: the first block is drawn above the second, though it comes first")
            HStack(spacing: -14) {
                Block("zIndex 1", tone: .strong)
                    .zIndex(1)
                Block("zIndex 0", tone: .accent)
            }
            Caption("alignmentGuide: the second block's leading guide is moved, so it starts 24 points further in")
            VStack(alignment: .leading, spacing: 4) {
                Block("A row")
                Block("A row with a guide", tone: .accent)
                    .alignmentGuide(.leading) { _ in -24 }
            }
            .outlined()
        }
    }
}

// MARK: - LAY-12

private struct HiddenViews: View {
    private enum Mode: String, CaseIterable {
        case shown = "Shown", hidden = "hidden()", clear = "opacity(0)", removed = "Removed"
    }

    @State private var mode = Mode.shown
    @State private var taps = 0

    var body: some View {
        Element(id: "LAY-12", title: "hidden", note: "Tap where B is. A view that is hidden or fully see-through keeps its space and takes no taps.") {
            Picker("B is", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("LAY-12-mode")
            HStack(spacing: 8) {
                Block("A")
                middle
                Block("C", tone: .strong)
            }
            .stage()
            .padding(.top, 8)
            Readout("\(explanation) · taps on B: \(taps)")
        }
    }

    @ViewBuilder
    private var middle: some View {
        let block = Block("B takes taps", tone: .accent)
            .onTapGesture { taps += 1 }
            .accessibilityIdentifier("LAY-12-b")
        switch mode {
        case .shown: block
        case .hidden: block.hidden()
        case .clear: block.opacity(0)
        case .removed: EmptyView()
        }
    }

    private var explanation: String {
        switch mode {
        case .shown: "drawn"
        case .hidden: "not drawn, space kept, no taps"
        case .clear: "see-through, space kept, no taps"
        case .removed: "not in the tree"
        }
    }
}

// MARK: - LAY-13

private struct SafeArea: View {
    var body: some View {
        Element(
            id: "LAY-13",
            title: "The safe area",
            note: "The safe area belongs to a whole screen, so most of this row opens screens of its own."
        ) {
            Caption("safeAreaPadding: the blocks start 24 points in, and scroll out to the band's edge")
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(1...12, id: \.self) { number in
                        Block("Block \(number)", tone: number.isMultiple(of: 2) ? .accent : .plain)
                    }
                }
                .padding(.vertical, 8)
            }
            .safeAreaPadding(.horizontal, 24)
            .scrollIndicators(.hidden)
            .background(Theme.surfaceContainerLow, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .accessibilityIdentifier("LAY-13-padding")
            Caption("scenePadding: the padding the system chooses for the edge of a scene")
            Block("scenePadding")
                .scenePadding(.horizontal)
                .outlined()
            VStack(spacing: 8) {
                DemoLink("Edge to edge, and the insets", id: "LAY-13-edge")
                DemoLink("safeAreaInset and the keyboard", id: "LAY-13-inset")
                if #available(iOS 26, *) {
                    DemoLink("safeAreaBar", id: "LAY-13-bar")
                } else {
                    NeedsNewerSystem(version: "26")
                }
            }
            .padding(.top, 12)
        }
    }
}

// MARK: - LAY-14

private struct LayoutDirections: View {
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        Element(id: "LAY-14", title: "Layout direction") {
            Readout("this page is: \(direction == .rightToLeft ? "right to left" : "left to right")")
            Caption("The same row, forced left to right")
            row.environment(\.layoutDirection, .leftToRight)
                .accessibilityIdentifier("LAY-14-ltr")
            Caption("And forced right to left")
            row.environment(\.layoutDirection, .rightToLeft)
                .accessibilityIdentifier("LAY-14-rtl")
            Caption("A drawn shape in a right-to-left row: it mirrors by itself, unless its layoutDirectionBehavior is fixed")
            HStack(spacing: 16) {
                ArrowShape()
                    .fill(Theme.accent)
                    .frame(width: 44, height: 24)
                ArrowShape(fixed: true)
                    .fill(Theme.onSurfaceVariant)
                    .frame(width: 44, height: 24)
                Spacer()
            }
            .stage()
            .environment(\.layoutDirection, .rightToLeft)
            Caption("An image in a right-to-left row: with flipsForRightToLeftLayoutDirection, and without")
            HStack(spacing: 16) {
                Image(systemName: "airplane")
                    .flipsForRightToLeftLayoutDirection(true)
                    .foregroundStyle(Theme.accent)
                Image(systemName: "airplane")
                    .foregroundStyle(Theme.onSurfaceVariant)
                Spacer()
            }
            .font(.title2)
            .stage()
            .environment(\.layoutDirection, .rightToLeft)
            Caption("Symbols in a right-to-left row: chevron.forward mirrors itself, a clock does not")
            HStack(spacing: 16) {
                Image(systemName: "chevron.forward")
                Image(systemName: "clock")
                Image(systemName: "list.bullet")
                Spacer()
            }
            .font(.title2)
            .foregroundStyle(Theme.onSurface)
            .stage()
            .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private var row: some View {
        HStack(spacing: 8) {
            Image(systemName: "chevron.backward")
            Text("Back")
            Spacer()
            Text("$129.00").monospacedDigit()
            Image(systemName: "cart")
        }
        .appFont(.bodyMedium)
        .foregroundStyle(Theme.onSurface)
        .padding(12)
        .background(Theme.surfaceContainerLow)
        .overlay(alignment: .leading) {
            Rectangle().fill(Theme.accent).frame(width: 4)
        }
    }
}

/// An arrow that points along the x axis. From iOS 17 a shape is mirrored in a right-to-left
/// layout unless it says that it is fixed.
private struct ArrowShape: Shape {
    var fixed = false

    nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior {
        fixed ? .fixed : .mirrors
    }

    nonisolated func path(in rect: CGRect) -> Path {
        var path = Path()
        let head = rect.height
        path.move(to: CGPoint(x: rect.minX, y: rect.midY - rect.height / 6))
        path.addLine(to: CGPoint(x: rect.maxX - head, y: rect.midY - rect.height / 6))
        path.addLine(to: CGPoint(x: rect.maxX - head, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX - head, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - head, y: rect.midY + rect.height / 6))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY + rect.height / 6))
        path.closeSubpath()
        return path
    }
}

// MARK: - LAY-51

private struct CustomContainers: View {
    var body: some View {
        Element(id: "LAY-51", title: "Custom containers") {
            if #available(iOS 18, *) {
                Caption("Group(subviews:): a container that shows its first three children and counts the rest")
                FirstThree {
                    Block("Linen")
                    Block("Wool")
                    Block("Cotton")
                    Block("Denim")
                    Block("Silk")
                }
                .accessibilityIdentifier("LAY-51-group")
                Caption("ForEach(subviews:): a container that puts a line after each child. The star comes from a containerValue the child sets.")
                Divided {
                    Text("Standard delivery")
                    Text("Express delivery")
                        .containerValue(\.isFeatured, true)
                    Text("Collect in store")
                }
                .accessibilityIdentifier("LAY-51-foreach")
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

@available(iOS 18, *)
private struct FirstThree<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        Group(subviews: content) { subviews in
            HStack(spacing: 8) {
                ForEach(subviews.prefix(3)) { subview in
                    subview
                }
                if subviews.count > 3 {
                    Text("+\(subviews.count - 3) more")
                        .appFont(.labelMedium)
                        .foregroundStyle(Theme.onSurfaceVariant)
                }
            }
        }
    }
}

@available(iOS 18, *)
private struct Divided<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(subviews: content) { subview in
                HStack(spacing: 8) {
                    subview
                    if subview.containerValues.isFeatured {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Theme.accent)
                    }
                }
                .appFont(.bodyMedium)
                .foregroundStyle(Theme.onSurface)
                .padding(.vertical, 10)
                Divider()
            }
        }
    }
}

@available(iOS 18, *)
nonisolated extension ContainerValues {
    /// Set by a child of `Divided` that should get a star.
    @Entry var isFeatured = false
}
