import SwiftUI
import UniformTypeIdentifiers

// Rows GES-08 to GES-11, GES-51 and GES-52 of the gestures section.

// MARK: - GES-08

struct DragAndDropRow: View {
    @State private var shelf = ["Shirt", "Shoes", "Hat"]
    @State private var bag: [String] = []
    @State private var shelfTargeted = false
    @State private var bagTargeted = false
    @State private var oldTargeted = false
    @State private var oldDrop = "nothing yet"

    var body: some View {
        Element(
            id: "GES-08",
            title: "Drag and drop",
            note: "Press and hold a chip until it lifts, then drag it. The system draws the lifted copy, not the app."
        ) {
            Caption("draggable and dropDestination: move the chips between the two areas")
            zone("Shelf", items: shelf, targeted: shelfTargeted)
                .dropDestination(for: String.self) { names, _ in
                    move(names, toBag: false)
                } isTargeted: { over in
                    shelfTargeted = over
                }
                .accessibilityIdentifier("GES-08-shelf")
            zone("Bag", items: bag, targeted: bagTargeted)
                .dropDestination(for: String.self) { names, _ in
                    move(names, toBag: true)
                } isTargeted: { over in
                    bagTargeted = over
                }
                .accessibilityIdentifier("GES-08-bag")
            Readout("shelf: \(shelf.count), bag: \(bag.count)")

            Caption("onDrag and onDrop, the older pair: the drop reads the text from an item provider")
            HStack(spacing: 12) {
                Block("Scarf", tone: .accent)
                    .onDrag {
                        NSItemProvider(object: "Scarf" as NSString)
                    }
                    .accessibilityIdentifier("GES-08-old-chip")
                Text("Drop here")
                    .appFont(.labelMedium)
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        oldTargeted ? Theme.accentContainer : Theme.surfaceContainerHigh,
                        in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    )
                    .onDrop(of: [.plainText], isTargeted: $oldTargeted) { providers in
                        guard let provider = providers.first else { return false }
                        _ = provider.loadObject(ofClass: String.self) { text, _ in
                            Task { @MainActor in
                                oldDrop = text ?? "not text"
                            }
                        }
                        return true
                    }
                    .accessibilityIdentifier("GES-08-old-target")
            }
            Readout("dropped: \(oldDrop)")
        }
    }

    private func zone(_ title: String, items: [String], targeted: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .appFont(.labelSmall)
                .foregroundStyle(Theme.onSurfaceVariant)
            FlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { name in
                    Block(name, tone: .strong)
                        .draggable(name)
                        .accessibilityIdentifier("GES-08-\(name)")
                }
                if items.isEmpty {
                    Text("Empty")
                        .appFont(.labelMedium)
                        .foregroundStyle(Theme.onSurfaceVariant)
                        .padding(.vertical, 8)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
        .background(
            targeted ? Theme.accentContainer : Theme.surfaceContainerHigh,
            in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
        )
    }

    private func move(_ names: [String], toBag: Bool) -> Bool {
        // Only the chips of this row count. Text dragged in from another app is refused.
        let known = names.filter { shelf.contains($0) || bag.contains($0) }
        guard !known.isEmpty else { return false }
        withAnimation(.snappy) {
            shelf.removeAll { known.contains($0) }
            bag.removeAll { known.contains($0) }
            if toBag {
                bag.append(contentsOf: known)
            } else {
                shelf.append(contentsOf: known)
            }
        }
        return true
    }
}

// MARK: - GES-09

struct FocusKeysHoverRow: View {
    @FocusState private var focused: Bool
    @State private var lastKey = "none"
    @State private var shortcutUses = 0
    @State private var pointerOver = false

    var body: some View {
        Element(
            id: "GES-09",
            title: "Focus, keys and hover",
            note: "Input that does not come from a finger. It needs a hardware keyboard or a pointer: "
                + "on an iPhone with neither, the lines below stay as they are."
        ) {
            Caption("focusable and onKeyPress: Tab brings the focus here, then every key is reported")
            GesturePad(height: 64) {
                PadLabel(focused ? "Has the focus. Press a key." : "Not focused")
            }
            .overlay {
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .strokeBorder(Theme.accent, lineWidth: focused ? 2 : 0)
            }
            .focusable()
            .focused($focused)
            .onKeyPress { press in
                // Tab is left alone, so the focus can move on.
                guard press.key != .tab else { return .ignored }
                lastKey = name(of: press)
                return .handled
            }
            .accessibilityIdentifier("GES-09-focus")
            Readout("focused: \(focused ? "yes" : "no"), last key: \(lastKey)")

            Caption("keyboardShortcut: Command-K presses the button")
            Button("Count") {
                shortcutUses += 1
            }
            .buttonStyle(.bordered)
            .keyboardShortcut("k", modifiers: .command)
            .accessibilityIdentifier("GES-09-shortcut")
            Readout("pressed: \(shortcutUses)")

            Caption("onHover and hoverEffect: a pointer over the view, on an iPad with a trackpad or a mouse")
            GesturePad(height: 64) {
                PadLabel(pointerOver ? "The pointer is here" : "No pointer here")
            }
            .onHover { over in
                pointerOver = over
            }
            .hoverEffect(.highlight)
            .accessibilityIdentifier("GES-09-hover")
            Readout("pointer over: \(pointerOver ? "yes" : "no")")
        }
    }

    private func name(of press: KeyPress) -> String {
        switch press.key {
        case .upArrow: "up arrow"
        case .downArrow: "down arrow"
        case .leftArrow: "left arrow"
        case .rightArrow: "right arrow"
        case .return: "return"
        case .space: "space"
        case .escape: "escape"
        case .delete: "delete"
        default: press.characters.isEmpty ? "a key with no character" : press.characters
        }
    }
}

// MARK: - GES-10

struct TextLoupeRow: View {
    @State private var text = "Move the caret in this field: press and hold, then drag."

    var body: some View {
        Element(
            id: "GES-10",
            title: "The text loupe",
            note: "Press and hold on text, then drag. The system draws the loupe, the selection handles and the Copy menu "
                + "above the app: they are not views of the app."
        ) {
            Caption("Text with textSelection(.enabled)")
            Text("Order 1042 leaves the warehouse on Tuesday and arrives two days later.")
                .appFont(.bodyLarge)
                .foregroundStyle(Theme.onSurface)
                .textSelection(.enabled)
                .accessibilityIdentifier("GES-10-text")

            Caption("TextEditor")
            TextEditor(text: $text)
                .appFont(.bodyLarge)
                .scrollContentBackground(.hidden)
                .padding(8)
                .frame(height: 96)
                .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                .accessibilityIdentifier("GES-10-editor")
        }
    }
}

// MARK: - GES-11

struct SystemGestureAreasRow: View {
    var body: some View {
        Element(
            id: "GES-11",
            title: "System gesture areas",
            note: "The edges of the screen belong to the system first: back from the leading edge, home from the bottom. "
                + "A screen can ask the system to wait, and to hide the home indicator. Both hold for a whole screen."
        ) {
            DemoLink("Open the screen", id: "GES-11-edges")
        }
    }
}

struct SystemGestureAreasDemo: View {
    @State private var deferBottom = false
    @State private var hideOverlays = false
    @State private var drags = 0
    @State private var last = "nothing yet"

    var body: some View {
        DemoPage(title: "System gesture areas", id: "GES-11-edges") {
            VStack(alignment: .leading, spacing: 12) {
                Toggle("defersSystemGestures at the bottom edge", isOn: $deferBottom)
                    .accessibilityIdentifier("GES-11-defer")
                Text("On: the first swipe up from the bottom edge goes to the app, and only a second one goes home.")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                Toggle("persistentSystemOverlays hidden", isOn: $hideOverlays)
                    .accessibilityIdentifier("GES-11-overlays")
                Text("On: the home indicator fades out after a moment.")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                Text("Back swipe: drag from the leading edge of the screen. The system takes that drag before the app sees it.")
                    .appFont(.bodySmall)
                    .foregroundStyle(Theme.onSurfaceVariant)
                Readout("drags the area got: \(drags), last: \(last)")
                    .accessibilityIdentifier("GES-11-readout")
                Theme.surfaceContainerHigh
                    .overlay {
                        PadLabel("This area reaches the bottom edge of the screen. Drag in it, and up from the edge.")
                    }
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: Radius.medium, topTrailingRadius: Radius.medium, style: .continuous))
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 12).onEnded { drag in
                            drags += 1
                            last = "moved \(Int(drag.translation.width)), \(Int(drag.translation.height))"
                        }
                    )
                    .ignoresSafeArea(edges: .bottom)
                    .accessibilityIdentifier("GES-11-area")
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .background(Theme.background)
        }
        .defersSystemGestures(on: deferBottom ? .bottom : [])
        .persistentSystemOverlays(hideOverlays ? .hidden : .automatic)
    }
}

// MARK: - GES-51

struct CombinedGesturesRow: View {
    private enum Hold: Equatable {
        case idle, held, dragging(CGSize)
    }

    private enum Parent: String, CaseIterable {
        case gesture, highPriorityGesture, simultaneousGesture
    }

    @State private var exclusiveDouble = 0
    @State private var exclusiveSingle = 0
    @State private var bothDouble = 0
    @State private var bothSingle = 0
    @GestureState private var hold = Hold.idle
    @State private var place = CGSize.zero
    @State private var parent = Parent.gesture
    @State private var parentTaps = 0
    @State private var childTaps = 0

    var body: some View {
        Element(
            id: "GES-51",
            title: "Gestures put together",
            note: "Two gestures on one view, and a gesture on a view around another. The lines say which of them got the touch."
        ) {
            Caption("exclusively: a double tap is tried first, and a single tap counts only when it fails")
            GesturePad(height: 64) {
                PadLabel("Tap once, or twice")
            }
            .gesture(
                TapGesture(count: 2)
                    .onEnded { exclusiveDouble += 1 }
                    .exclusively(before: TapGesture().onEnded { exclusiveSingle += 1 })
            )
            .accessibilityIdentifier("GES-51-exclusive")
            Readout("double: \(exclusiveDouble), single: \(exclusiveSingle)")

            Caption("simultaneously: the same two gestures, and both count")
            GesturePad(height: 64) {
                PadLabel("Tap once, or twice")
            }
            .gesture(
                TapGesture(count: 2)
                    .onEnded { bothDouble += 1 }
                    .simultaneously(with: TapGesture().onEnded { bothSingle += 1 })
            )
            .accessibilityIdentifier("GES-51-simultaneous")
            Readout("double: \(bothDouble), single: \(bothSingle)")

            Caption("sequenced: a long press, and only then a drag")
            GesturePad(height: 160) {
                Swatch(side: 56)
                    .scaleEffect(hold == .idle ? 1 : 1.15)
                    .offset(x: place.width + moved.width, y: place.height + moved.height)
                    .animation(.easeOut(duration: 0.15), value: hold == .idle)
                    .gesture(
                        LongPressGesture(minimumDuration: 0.4)
                            .sequenced(before: DragGesture())
                            .updating($hold) { value, state, _ in
                                switch value {
                                case .second(true, let drag):
                                    state = drag.map { .dragging($0.translation) } ?? .held
                                default:
                                    state = .idle
                                }
                            }
                            .onEnded { value in
                                guard case .second(true, let drag?) = value else { return }
                                place = limited(
                                    CGSize(
                                        width: place.width + drag.translation.width,
                                        height: place.height + drag.translation.height
                                    )
                                )
                            }
                    )
                    .accessibilityIdentifier("GES-51-sequenced")
            }
            Readout("now: \(holdName)")

            Caption("A tap on the outer view, added in three ways, around a view with a tap of its own")
            Picker("The outer view's tap", selection: $parent) {
                ForEach(Parent.allCases, id: \.self) { way in
                    Text(way.rawValue).tag(way)
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("GES-51-parent-way")
            outer
            Readout("outer: \(parentTaps), inner: \(childTaps)")
            Text(parentNote)
                .appFont(.bodySmall)
                .foregroundStyle(Theme.onSurfaceVariant)
        }
    }

    private var moved: CGSize {
        if case .dragging(let translation) = hold {
            return limited(CGSize(width: place.width + translation.width, height: place.height + translation.height))
                .minus(place)
        }
        return .zero
    }

    private var holdName: String {
        switch hold {
        case .idle: "waiting for a long press"
        case .held: "held, ready to drag"
        case .dragging: "dragging"
        }
    }

    private func limited(_ size: CGSize) -> CGSize {
        CGSize(width: min(max(size.width, -110), 110), height: min(max(size.height, -44), 44))
    }

    @ViewBuilder
    private var outer: some View {
        let inner = Block("Inner view", tone: .strong)
            .onTapGesture {
                childTaps += 1
            }
            .accessibilityIdentifier("GES-51-inner")
        let pad = GesturePad(height: 88) {
            inner
        }
        let tap = TapGesture().onEnded {
            parentTaps += 1
        }
        Group {
            switch parent {
            case .gesture: pad.gesture(tap)
            case .highPriorityGesture: pad.highPriorityGesture(tap)
            case .simultaneousGesture: pad.simultaneousGesture(tap)
            }
        }
        .accessibilityIdentifier("GES-51-outer")
    }

    private var parentNote: String {
        switch parent {
        case .gesture: "gesture: a tap on the inner view goes to the inner view only."
        case .highPriorityGesture: "highPriorityGesture: the outer view takes the tap, also on the inner view."
        case .simultaneousGesture: "simultaneousGesture: a tap on the inner view counts for both."
        }
    }
}

private extension CGSize {
    nonisolated func minus(_ other: CGSize) -> CGSize {
        CGSize(width: width - other.width, height: height - other.height)
    }
}

// MARK: - GES-52

struct HitTestingRow: View {
    @State private var layerTakesTouches = true
    @State private var buttonTaps = 0
    @State private var layerTaps = 0
    @State private var circleTaps = 0
    @State private var plainRowTaps = 0
    @State private var shapedRowTaps = 0

    var body: some View {
        Element(
            id: "GES-52",
            title: "Hit testing",
            note: "Where a touch lands is not always where something is drawn: a view can let touches through, "
                + "and the area that counts can have another shape than the view."
        ) {
            Caption("allowsHitTesting: a tinted layer over a button")
            Toggle("The layer takes the touches", isOn: $layerTakesTouches)
                .accessibilityIdentifier("GES-52-layer-switch")
            ZStack {
                Button("Under the layer") {
                    buttonTaps += 1
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("GES-52-button")
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .fill(Theme.accent.opacity(0.18))
                    .onTapGesture {
                        layerTaps += 1
                    }
                    .allowsHitTesting(layerTakesTouches)
                    .accessibilityIdentifier("GES-52-layer")
            }
            .frame(maxWidth: .infinity)
            .frame(height: 76)
            Readout("button: \(buttonTaps), layer: \(layerTaps)")

            Caption(
                "contentShape(Circle()): the corners of the square do not count. The system is forgiving at the edge: "
                    + "a tap a little outside the circle still counts"
            )
            Rectangle()
                .fill(Theme.surfaceContainerHigh)
                .frame(width: 168, height: 168)
                .overlay {
                    Circle()
                        .fill(Theme.accentContainer)
                }
                .overlay {
                    PadLabel("Tap")
                }
                .contentShape(Circle())
                .onTapGesture {
                    circleTaps += 1
                }
                .accessibilityIdentifier("GES-52-circle")
            Readout("in the circle: \(circleTaps)")

            Caption("A row with a gap. With no contentShape, only the text and the symbol take the tap")
            row("No contentShape")
                .onTapGesture {
                    plainRowTaps += 1
                }
                .accessibilityIdentifier("GES-52-row-plain")
            row("contentShape(Rectangle())")
                .contentShape(Rectangle())
                .onTapGesture {
                    shapedRowTaps += 1
                }
                .accessibilityIdentifier("GES-52-row-shaped")
            Readout("first row: \(plainRowTaps), second row: \(shapedRowTaps)")
        }
    }

    private func row(_ title: String) -> some View {
        HStack {
            Text(title)
                .appFont(.bodyMedium)
                .foregroundStyle(Theme.onSurface)
            Spacer()
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.onSurfaceVariant)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .outlined()
    }
}
