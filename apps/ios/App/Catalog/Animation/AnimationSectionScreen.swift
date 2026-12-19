import SwiftUI

/// Catalog section ANI: views that change over time, by themselves or because of a tap.
/// Rows ANI-01 to ANI-10 are shared with Android; ANI-51 exists in SwiftUI only.
struct AnimationSectionScreen: View {
    var body: some View {
        SectionPage(title: "Animation", code: "ANI") {
            Transitions()
            ContentTransitions()
            CrossFade()
            AnimatedValues()
            AnimatedSize()
            SelfRunning()
            MatchedGeometry()
            GestureDriven()
            AnimationsOff()
            AppMadeAnimations()
        }
    }
}

// MARK: - ANI-01

private struct Transitions: View {
    private struct Kind: Identifiable {
        let name: String
        let transition: AnyTransition

        var id: String { name }
    }

    private let kinds = [
        Kind(name: "opacity", transition: .opacity),
        Kind(name: "slide", transition: .slide),
        Kind(name: "move, from the top", transition: .move(edge: .top)),
        Kind(name: "scale", transition: .scale),
        Kind(name: "push, from the bottom", transition: .push(from: .bottom)),
        Kind(name: "blurReplace", transition: AnyTransition(.blurReplace)),
        Kind(name: "asymmetric", transition: .asymmetric(insertion: .move(edge: .leading), removal: .opacity)),
        Kind(name: "combined", transition: .scale.combined(with: .opacity)),
    ]

    @State private var shown = true

    var body: some View {
        Element(
            id: "ANI-01",
            title: "transition",
            note: "Each box leaves the view tree and comes back. The transition is how it goes and how it arrives."
        ) {
            Button(shown ? "Hide the boxes" : "Show the boxes") {
                withAnimation(.easeInOut(duration: 0.6)) {
                    shown.toggle()
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("ANI-01-toggle")
            FlowLayout(spacing: 4) {
                ForEach(kinds) { kind in
                    Tile(kind.name, width: 100) {
                        ZStack {
                            if shown {
                                Swatch(side: 48)
                                    .transition(kind.transition)
                            }
                        }
                        .frame(width: 100, height: 64)
                        .clipped()
                    }
                }
            }
            Readout("boxes in the view tree: \(shown ? kinds.count : 0)")
        }
    }
}

// MARK: - ANI-02

private struct ContentTransitions: View {
    private let statuses = ["Order placed", "Packed", "On its way", "Delivered"]

    @State private var count = 12
    @State private var step = 0
    @State private var strong = false

    var body: some View {
        Element(id: "ANI-02", title: "contentTransition", note: "The view stays; what it shows changes.") {
            Caption("numericText: only the digits that change roll")
            HStack(spacing: 12) {
                Button {
                    withAnimation { count -= 1 }
                } label: {
                    // The minus symbol is a thin line; the frame gives its button the height of the plus one.
                    Image(systemName: "minus")
                        .frame(width: 20, height: 20)
                }
                .accessibilityLabel("Minus")
                .accessibilityIdentifier("ANI-02-minus")
                Text(String(count))
                    .font(.system(.title, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.onSurface)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(count)))
                    .frame(minWidth: 56)
                    .accessibilityIdentifier("ANI-02-count")
                Button {
                    withAnimation { count += 1 }
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 20, height: 20)
                }
                .accessibilityLabel("Plus")
                .accessibilityIdentifier("ANI-02-plus")
                Button("Add 99") {
                    withAnimation { count += 99 }
                }
                .accessibilityIdentifier("ANI-02-jump")
            }
            .buttonStyle(.bordered)
            Caption("interpolate: tap the text, and the same text changes weight and color")
            Button {
                withAnimation(.easeInOut(duration: 0.6)) { strong.toggle() }
            } label: {
                Text("Free delivery")
                    .font(.system(size: 20, weight: strong ? .black : .light))
                    .foregroundStyle(strong ? Theme.accent : Theme.onSurface)
                    .contentTransition(.interpolate)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("ANI-02-interpolate")
            Caption("A swap: a new id makes a new view, and a transition takes the old one away")
            HStack(spacing: 12) {
                Text(statuses[step])
                    .appFont(.titleMedium)
                    .foregroundStyle(Theme.onSurface)
                    .id(step)
                    .transition(.push(from: .bottom))
                    .frame(width: 140, alignment: .leading)
                    .clipped()
                Button("Next status") {
                    withAnimation(.snappy) {
                        step = (step + 1) % statuses.count
                    }
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("ANI-02-next")
            }
        }
    }
}

// MARK: - ANI-03

private struct CrossFade: View {
    @State private var grid = false

    var body: some View {
        Element(
            id: "ANI-03",
            title: "Cross-fade between two layouts",
            note: "While the fade runs, both layouts are in the view tree, one over the other."
        ) {
            Picker("Layout", selection: $grid.animation(.easeInOut(duration: 0.8))) {
                Text("List").tag(false)
                Text("Grid").tag(true)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("ANI-03-layout")
            ZStack(alignment: .topLeading) {
                if grid {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(1...6, id: \.self) { number in
                            ShopImage(url: DemoImages.product(number))
                                .frame(height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                        }
                    }
                    .transition(.opacity)
                } else {
                    VStack(spacing: 8) {
                        ForEach(1...3, id: \.self) { number in
                            HStack(spacing: 12) {
                                ShopImage(url: DemoImages.product(number))
                                    .frame(width: 34, height: 34)
                                    .clipShape(RoundedRectangle(cornerRadius: Radius.extraSmall, style: .continuous))
                                Text(ShopData.products[number - 1].name)
                                    .appFont(.bodyMedium)
                                    .foregroundStyle(Theme.onSurface)
                                Spacer()
                            }
                        }
                    }
                    .transition(.opacity)
                }
            }
            .frame(height: 120, alignment: .top)
            .padding(.top, 8)
        }
    }
}

// MARK: - ANI-04

private struct AnimatedValues: View {
    private struct Curve: Identifiable {
        let name: String
        let animation: Animation

        var id: String { name }
    }

    private let curves = [
        Curve(name: "linear", animation: .linear(duration: 1)),
        Curve(name: "easeInOut", animation: .easeInOut(duration: 1)),
        Curve(name: "spring", animation: .spring(duration: 1, bounce: 0.3)),
        Curve(name: "bouncy", animation: .bouncy(duration: 1, extraBounce: 0.2)),
        Curve(name: "snappy", animation: .snappy(duration: 1)),
    ]

    @State private var moved = false
    @State private var changed = false

    var body: some View {
        Element(id: "ANI-04", title: "withAnimation, animation") {
            Caption("animation(_:value:): five dots get the same change, each with a curve of its own")
            VStack(spacing: 6) {
                ForEach(curves) { curve in
                    HStack(spacing: 8) {
                        Text(curve.name)
                            .appFont(.labelSmall)
                            .foregroundStyle(Theme.onSurfaceVariant)
                            .frame(width: 64, alignment: .leading)
                        ZStack {
                            Capsule()
                                .fill(Theme.surfaceContainerHighest)
                                .frame(height: 6)
                                .padding(.horizontal, 9)
                            Circle()
                                .fill(Theme.accent)
                                .frame(width: 18, height: 18)
                                .frame(maxWidth: .infinity, alignment: moved ? .trailing : .leading)
                                .animation(curve.animation, value: moved)
                        }
                    }
                    .frame(height: 22)
                }
            }
            Button("Move the dots") {
                moved.toggle()
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("ANI-04-move")
            Caption("withAnimation: one change animates the size, the offset, the color and the corners together")
            RoundedRectangle(cornerRadius: changed ? 36 : 8, style: .continuous)
                .fill(changed ? Theme.accent : Theme.primary)
                .frame(width: changed ? 140 : 72, height: 72)
                .offset(x: changed ? 80 : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("ANI-04-box")
            Button("Change the box") {
                withAnimation(.spring(duration: 0.7, bounce: 0.35)) {
                    changed.toggle()
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("ANI-04-change")
        }
    }
}

// MARK: - ANI-05

private struct AnimatedSize: View {
    @State private var expanded = false
    @State private var grouped = true
    @State private var height: CGFloat = 0

    var body: some View {
        Element(
            id: "ANI-05",
            title: "A size that animates",
            note: "The card grows over half a second, and the rows under it move down with it."
        ) {
            Toggle("geometryGroup on the details", isOn: $grouped)
                .accessibilityIdentifier("ANI-05-grouped")
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        expanded.toggle()
                    }
                } label: {
                    HStack {
                        Text("Delivery and returns")
                            .appFont(.titleSmall)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .rotationEffect(.degrees(expanded ? 180 : 0))
                    }
                    .foregroundStyle(Theme.onSurface)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("ANI-05-toggle")
                if expanded {
                    details
                        .modifier(Grouped(on: grouped))
                        .transition(.opacity)
                }
            }
            .padding(16)
            .background(Theme.surfaceContainer, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { newHeight in
                height = newHeight
            }
            .accessibilityIdentifier("ANI-05-card")
            Readout("card height: \(Int(height)) pt")
            Caption("geometryGroup makes the details one unit that takes its place from the card's animated frame, so its lines do not each work out a path of their own")
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 6) {
            detail("Free delivery over 50", symbol: "shippingbox")
            detail("Returns within 30 days", symbol: "arrow.uturn.backward")
            detail("Pay when it arrives", symbol: "creditcard")
        }
        .appFont(.bodyMedium)
        .foregroundStyle(Theme.onSurfaceVariant)
    }

    /// The symbols have different widths. One frame for all of them lines the texts up.
    private func detail(_ text: String, symbol: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .frame(width: 24)
            Text(text)
        }
    }
}

private struct Grouped: ViewModifier {
    let on: Bool

    func body(content: Content) -> some View {
        if on {
            content.geometryGroup()
        } else {
            content
        }
    }
}
