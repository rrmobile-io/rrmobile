import AuthenticationServices
import SwiftUI

/// Catalog section BTN: every button SwiftUI ships.
/// Rows BTN-01 to BTN-11 are shared with Android; BTN-51 to BTN-54 exist in SwiftUI only.
struct ButtonsSectionScreen: View {
    var body: some View {
        SectionPage(title: "Buttons", code: "BTN") {
            ButtonStyles()
            IconOnlyButtons()
            ToggleButtons()
            ControlGroups()
            MenuWithPrimaryAction()
            SegmentedPickers()
            LargerTouchArea()
            CustomButtonStyles()
            SystemButtons()
            RepeatingButton()
            SignInWithApple()
        }
    }
}

// MARK: - BTN-01

private struct ButtonStyles: View {
    @State private var taps = 0

    private let sizes: [(String, ControlSize)] = [
        ("mini", .mini), ("small", .small), ("regular", .regular), ("large", .large), ("extraLarge", .extraLarge),
    ]

    private var roleButtons: some View {
        FlowLayout(spacing: 8) {
            Button("Destructive", role: .destructive) { taps += 1 }
            Button("Cancel", role: .cancel) { taps += 1 }
            if #available(iOS 26, *) {
                Button("Confirm", role: .confirm) { taps += 1 }
                Button("Close", role: .close) { taps += 1 }
            }
        }
        .buttonStyle(.bordered)
    }

    var body: some View {
        Element(id: "BTN-01", title: "Button and buttonStyle") {
            Caption("buttonStyle")
            FlowLayout(spacing: 8) {
                Button("Automatic") { taps += 1 }
                    .buttonStyle(.automatic)
                    .accessibilityIdentifier("BTN-01-automatic")
                Button("Bordered") { taps += 1 }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("BTN-01-bordered")
                Button("Prominent") { taps += 1 }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("BTN-01-prominent")
                Button("Borderless") { taps += 1 }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("BTN-01-borderless")
                Button("Plain") { taps += 1 }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("BTN-01-plain")
            }
            Readout("taps: \(taps)")
            Caption("Glass and glass prominent")
            if #available(iOS 26, *) {
                HStack(spacing: 8) {
                    Button("Glass") { taps += 1 }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier("BTN-01-glass")
                    Button("Glass prominent") { taps += 1 }
                        .buttonStyle(.glassProminent)
                        .accessibilityIdentifier("BTN-01-glass-prominent")
                }
            } else {
                NeedsNewerSystem(version: "26")
            }
            Caption("Roles, under the page's tint: a tint that is set wins over the role's color")
            roleButtons
            Caption("Roles, with the tint taken away: the app's accent color, and red for destructive")
            roleButtons
                .tint(nil)
            Caption("controlSize")
            FlowLayout(spacing: 8) {
                ForEach(sizes, id: \.0) { name, size in
                    Button(name) { taps += 1 }
                        .controlSize(size)
                }
            }
            .buttonStyle(.bordered)
            Caption("buttonBorderShape")
            FlowLayout(spacing: 8) {
                Button("automatic") { taps += 1 }
                    .buttonBorderShape(.automatic)
                Button("capsule") { taps += 1 }
                    .buttonBorderShape(.capsule)
                Button("roundedRectangle") { taps += 1 }
                    .buttonBorderShape(.roundedRectangle)
                Button("radius 2") { taps += 1 }
                    .buttonBorderShape(.roundedRectangle(radius: 2))
                Button("Add", systemImage: "plus") { taps += 1 }
                    .labelStyle(.iconOnly)
                    .buttonBorderShape(.circle)
            }
            .buttonStyle(.bordered)
            Caption("With an icon")
            HStack(spacing: 8) {
                Button("Add to bag", systemImage: "bag") { taps += 1 }
                    .buttonStyle(.borderedProminent)
                Button("Share", systemImage: "square.and.arrow.up") { taps += 1 }
                    .buttonStyle(.bordered)
            }
            Caption("Disabled")
            HStack(spacing: 8) {
                Button("Prominent") {}
                    .buttonStyle(.borderedProminent)
                Button("Bordered") {}
                    .buttonStyle(.bordered)
                Button("Borderless") {}
                    .buttonStyle(.borderless)
            }
            .disabled(true)
            Caption("tint")
            HStack(spacing: 8) {
                Button("Prominent") { taps += 1 }
                    .buttonStyle(.borderedProminent)
                Button("Bordered") { taps += 1 }
                    .buttonStyle(.bordered)
                Button("Borderless") { taps += 1 }
                    .buttonStyle(.borderless)
            }
            .tint(Theme.accent)
        }
    }
}

// MARK: - BTN-02

private struct IconOnlyButtons: View {
    @State private var last = "none"

    var body: some View {
        Element(
            id: "BTN-02",
            title: "Icon-only buttons",
            note: "Each button has a Label: the text is not drawn, but it is the button's accessibility label."
        ) {
            Caption("In a circle")
            HStack(spacing: 12) {
                iconButton("Favorite", symbol: "heart")
                    .buttonStyle(.bordered)
                iconButton("Share", symbol: "square.and.arrow.up")
                    .buttonStyle(.borderedProminent)
                iconButton("Delete", symbol: "trash")
                    .buttonStyle(.bordered)
                    .tint(Theme.error)
            }
            .buttonBorderShape(.circle)
            Caption("In a capsule")
            HStack(spacing: 12) {
                iconButton("Previous", symbol: "chevron.backward")
                iconButton("Next", symbol: "chevron.forward")
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            Caption("With no border")
            HStack(spacing: 20) {
                iconButton("Edit", symbol: "pencil")
                iconButton("More", symbol: "ellipsis")
            }
            .buttonStyle(.borderless)
            Readout("last tapped: \(last)")
        }
    }

    private func iconButton(_ title: String, symbol: String) -> some View {
        Button {
            last = title
        } label: {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
        }
        .accessibilityIdentifier("BTN-02-\(title.lowercased())")
    }
}

// MARK: - BTN-03

private struct ToggleButtons: View {
    @State private var bold = true
    @State private var italic = false
    @State private var saved = false

    var body: some View {
        Element(id: "BTN-03", title: "Toggle as a button") {
            Caption("toggleStyle(.button), one on and one off")
            HStack(spacing: 8) {
                Toggle("Bold", systemImage: "bold", isOn: $bold)
                    .accessibilityIdentifier("BTN-03-bold")
                Toggle("Italic", systemImage: "italic", isOn: $italic)
                    .accessibilityIdentifier("BTN-03-italic")
            }
            .toggleStyle(.button)
            Caption("Icon only, tinted")
            Toggle(isOn: $saved) {
                Label("Saved", systemImage: saved ? "heart.fill" : "heart")
                    .labelStyle(.iconOnly)
            }
            .toggleStyle(.button)
            .tint(Theme.accent)
            .accessibilityIdentifier("BTN-03-saved")
            Caption("Disabled, on and off")
            HStack(spacing: 8) {
                Toggle("On", isOn: .constant(true))
                Toggle("Off", isOn: .constant(false))
            }
            .toggleStyle(.button)
            .disabled(true)
        }
    }
}

// MARK: - BTN-08

private struct ControlGroups: View {
    @State private var last = "none"

    var body: some View {
        Element(id: "BTN-08", title: "ControlGroup") {
            Caption("automatic")
            group.controlGroupStyle(.automatic)
            Caption("navigation")
            group.controlGroupStyle(.navigation)
            Caption("palette")
            group.controlGroupStyle(.palette)
            Caption("menu")
            group.controlGroupStyle(.menu)
            Caption("compactMenu")
            group.controlGroupStyle(.compactMenu)
            Caption("palette, inside a menu")
            Menu("Open the menu") {
                group.controlGroupStyle(.palette)
                Button("Select all", systemImage: "checklist") { last = "Select all" }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("BTN-08-menu")
            Readout("last action: \(last)")
        }
    }

    private var group: some View {
        ControlGroup {
            Button("Cut", systemImage: "scissors") { last = "Cut" }
            Button("Copy", systemImage: "doc.on.doc") { last = "Copy" }
            Button("Paste", systemImage: "doc.on.clipboard") { last = "Paste" }
        } label: {
            Label("Edit", systemImage: "pencil")
        }
    }
}

// MARK: - BTN-09

private struct MenuWithPrimaryAction: View {
    @State private var primary = 0
    @State private var chosen = "none"

    var body: some View {
        Element(
            id: "BTN-09",
            title: "Menu with a primary action",
            note: "A tap runs the action. A long press opens the menu."
        ) {
            Menu {
                Button("Add 1 to the bag", systemImage: "plus") { chosen = "Add 1" }
                Button("Add 2 to the bag", systemImage: "plus.square.on.square") { chosen = "Add 2" }
                Divider()
                Button("Save for later", systemImage: "heart") { chosen = "Save for later" }
            } label: {
                Label("Add to bag", systemImage: "bag")
            } primaryAction: {
                primary += 1
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("BTN-09-menu")
            Readout("primary action: \(primary) times")
            Readout("chosen from the menu: \(chosen)")
            Caption("A menu with no primary action, for comparison")
            Menu("Sort by") {
                Button("Newest") { chosen = "Newest" }
                Button("Price, low to high") { chosen = "Price, low to high" }
                Button("Price, high to low") { chosen = "Price, high to low" }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("BTN-09-plain-menu")
        }
    }
}

// MARK: - BTN-10

private struct SegmentedPickers: View {
    @State private var size = "M"
    @State private var layout = "grid"

    var body: some View {
        Element(id: "BTN-10", title: "Picker with the segmented style") {
            Caption("With text")
            Picker("Size", selection: $size) {
                ForEach(["XS", "S", "M", "L", "XL"], id: \.self) { size in
                    Text(size).tag(size)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("BTN-10-text")
            Readout("selected: \(size)")
            Caption("With icons")
            Picker("Layout", selection: $layout) {
                Label("Grid", systemImage: "square.grid.2x2").tag("grid")
                Label("List", systemImage: "list.bullet").tag("list")
                Label("Gallery", systemImage: "rectangle.grid.1x2").tag("gallery")
            }
            .pickerStyle(.segmented)
            .labelStyle(.iconOnly)
            .accessibilityIdentifier("BTN-10-icons")
            Readout("selected: \(layout)")
            Caption("Disabled")
            Picker("Size", selection: .constant("S")) {
                Text("S").tag("S")
                Text("M").tag("M")
            }
            .pickerStyle(.segmented)
            .disabled(true)
        }
    }
}

// MARK: - BTN-11

private struct LargerTouchArea: View {
    @State private var taps = 0

    var body: some View {
        Element(
            id: "BTN-11",
            title: "A touch area larger than the drawing",
            note: "The icon is 14 points wide. The dashed box, 64 points wide, is what takes the tap."
        ) {
            HStack(spacing: 24) {
                Button {
                    taps += 1
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 64, height: 64)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay {
                    Rectangle()
                        .strokeBorder(Theme.outline, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        .allowsHitTesting(false)
                }
                .accessibilityLabel("Close")
                .accessibilityIdentifier("BTN-11-button")
                Readout("taps: \(taps)")
            }
        }
    }
}

// MARK: - BTN-51

/// A style the app draws itself: the button shrinks and changes color while it is pressed.
private struct PressedColorStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .appFont(.labelLarge)
            .foregroundStyle(configuration.isPressed ? Theme.onAccent : Theme.onPrimary)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(configuration.isPressed ? Theme.accent : Theme.primary, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// A primitive style decides when the action runs. This one runs it when the finger
/// touches the button, not when it lifts.
private struct TouchDownStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .appFont(.labelLarge)
            .foregroundStyle(Theme.onSecondaryContainer)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Theme.secondaryContainer, in: Capsule())
            .onLongPressGesture(minimumDuration: 0) {
                configuration.trigger()
            }
    }
}

private struct CustomButtonStyles: View {
    @State private var released = 0
    @State private var touched = 0

    var body: some View {
        Element(id: "BTN-51", title: "ButtonStyle and PrimitiveButtonStyle") {
            Caption("A ButtonStyle: smaller and another color while pressed")
            Button("Press and hold") {
                released += 1
            }
            .buttonStyle(PressedColorStyle())
            .accessibilityIdentifier("BTN-51-pressed")
            Readout("ran on release: \(released) times")
            Caption("A PrimitiveButtonStyle: the action runs on touch down")
            Button("Touch") {
                touched += 1
            }
            .buttonStyle(TouchDownStyle())
            .accessibilityIdentifier("BTN-51-touch-down")
            Readout("ran on touch down: \(touched) times")
        }
    }
}

// MARK: - BTN-52

private struct SystemButtons: View {
    @State private var editMode = EditMode.inactive
    @State private var sizes = ["Small", "Medium", "Large"]
    @State private var listName = "Wishlist"
    @State private var pasted = "nothing yet"
    @FocusState private var renaming: Bool

    var body: some View {
        Element(
            id: "BTN-52",
            title: "System buttons",
            note: "The system supplies the label of each of these buttons, in the phone's language."
        ) {
            Caption("Link: opens the browser")
            Link("Open example.com", destination: URL(string: "https://example.com")!)
                .accessibilityIdentifier("BTN-52-link")
            Caption("ShareLink: opens the share sheet")
            ShareLink(item: URL(string: "https://example.com/shop/linen-button-midi")!)
                .accessibilityIdentifier("BTN-52-share")
            ShareLink("Share the product", item: "Linen Button Midi, $99.00")
                .buttonStyle(.bordered)
            Caption("EditButton: puts the list in edit mode")
            EditButton()
                .buttonStyle(.bordered)
                .accessibilityIdentifier("BTN-52-edit")
            Embedded(height: 176) {
                List {
                    ForEach(sizes, id: \.self) { size in
                        Text(size)
                    }
                    .onDelete { sizes.remove(atOffsets: $0) }
                    .onMove { sizes.move(fromOffsets: $0, toOffset: $1) }
                }
                .listStyle(.plain)
            }
            Caption("RenameButton: runs the rename action, here focusing the field")
            HStack {
                TextField("List name", text: $listName)
                    .textFieldStyle(.roundedBorder)
                    .focused($renaming)
                RenameButton()
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("BTN-52-rename")
            }
            .renameAction { renaming = true }
            Caption("PasteButton: reads the clipboard")
            PasteButton(payloadType: String.self) { strings in
                pasted = strings.first.map { String($0.prefix(40)) } ?? "nothing"
            }
            .accessibilityIdentifier("BTN-52-paste")
            Readout("pasted: \(pasted)")
        }
        .environment(\.editMode, $editMode)
    }
}

// MARK: - BTN-53

private struct RepeatingButton: View {
    @State private var count = 0

    var body: some View {
        Element(
            id: "BTN-53",
            title: "buttonRepeatBehavior",
            note: "Hold a button: its action runs again and again until the finger lifts."
        ) {
            HStack(spacing: 12) {
                Button("Less", systemImage: "minus") { count -= 1 }
                    .accessibilityIdentifier("BTN-53-less")
                Text("\(count)")
                    .appFont(.titleLarge)
                    .monospacedDigit()
                    .frame(minWidth: 56)
                    .accessibilityIdentifier("BTN-53-count")
                Button("More", systemImage: "plus") { count += 1 }
                    .accessibilityIdentifier("BTN-53-more")
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.bordered)
            .buttonRepeatBehavior(.enabled)
        }
    }
}

// MARK: - BTN-54

private struct SignInWithApple: View {
    @State private var result = "not tapped"

    var body: some View {
        Element(
            id: "BTN-54",
            title: "SignInWithAppleButton",
            note: "AuthenticationServices draws the button. The demo has no Sign in with Apple set up, so a tap ends in an error, and nobody is signed in."
        ) {
            Caption("black")
            button.signInWithAppleButtonStyle(.black)
                .accessibilityIdentifier("BTN-54-black")
            Caption("white")
            button.signInWithAppleButtonStyle(.white)
                .padding(8)
                .background(Color.gray, in: RoundedRectangle(cornerRadius: Radius.small))
            Caption("whiteOutline")
            button.signInWithAppleButtonStyle(.whiteOutline)
            Readout("result: \(result)")
        }
    }

    private var button: some View {
        SignInWithAppleButton(.signIn) { request in
            request.requestedScopes = []
        } onCompletion: { completion in
            switch completion {
            case .success: result = "the system answered"
            case .failure: result = "an error, as expected in the demo"
            }
        }
        .frame(height: 44)
    }
}
