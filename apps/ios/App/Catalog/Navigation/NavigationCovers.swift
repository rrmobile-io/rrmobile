import SwiftUI
import UIKit

// The screens that rows of section NAV open over the whole app. Each is the root of its own
// navigation: a tab view, a split view, a stack. Each takes the dismiss action at its root and
// hands it to its Close button, which sits in every navigation bar inside.

// MARK: - NAV-06, NAV-03, NAV-05: tabs made with Tab

/// Four tabs and a search tab, made with `Tab`. The variant adds what one row is about.
@available(iOS 18, *)
struct TabsDemo: View {
    enum Variant {
        /// Row NAV-06: the tab bar as it is.
        case plain
        /// Row NAV-03: the tab bar shrinks while a list scrolls down.
        case minimizing
        /// Row NAV-05: a view of the app's above the tab bar.
        case accessory
    }

    let variant: Variant

    @Environment(\.dismiss) private var dismiss
    @State private var selection = "shop"
    @State private var query = ""

    var body: some View {
        TabView(selection: $selection) {
            Tab("Shop", systemImage: "bag", value: "shop") {
                page("Shop")
            }
            Tab("Saved", systemImage: "heart", value: "saved") {
                page("Saved")
            }
            .badge(3)
            Tab("Orders", systemImage: "shippingbox", value: "orders") {
                page("Orders")
            }
            .badge("New")
            Tab("Account", systemImage: "person", value: "account") {
                page("Account")
            }
            Tab(value: "search", role: .search) {
                page("Search")
                    .searchable(text: $query, prompt: "Search the shop")
            }
        }
        .modifier(TabOptions(variant: variant))
        .accessibilityIdentifier("NAV-06-tabs-screen")
    }

    private var note: String {
        switch variant {
        case .plain:
            "Saved and Orders have a badge. The last tab has the search role: from iOS 26 the system draws it apart from the others."
        case .minimizing:
            "Scroll the rows down: the tab bar shrinks to the selected tab. Scroll up and it comes back."
        case .accessory:
            "The line above the tab bar is a tabViewBottomAccessory. It stays there on every tab."
        }
    }

    private func page(_ title: String) -> some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Selected tab", value: selection)
                        .accessibilityIdentifier("NAV-06-selected")
                } footer: {
                    Text(note)
                }
                Section("Rows to scroll") {
                    ForEach(1...40, id: \.self) { number in
                        Text("\(title) row \(number)")
                    }
                }
            }
            .navigationTitle(title)
            .toolbar {
                CloseCoverButton(id: "NAV-06-tabs") { dismiss() }
            }
            .screenName("catalog/NAV/NAV-06-tabs/\(title)")
        }
    }
}

@available(iOS 18, *)
private struct TabOptions: ViewModifier {
    let variant: TabsDemo.Variant

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            switch variant {
            case .plain:
                content
            case .minimizing:
                content.tabBarMinimizeBehavior(.onScrollDown)
            case .accessory:
                content.tabViewBottomAccessory {
                    HStack(spacing: 8) {
                        Image(systemName: "shippingbox.fill")
                        Text("Order RR-10482 arrives today")
                            .lineLimit(1)
                        Spacer()
                        Button("Track") {}
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 16)
                    .accessibilityIdentifier("NAV-05-accessory")
                }
            }
        } else {
            content
        }
    }
}

// MARK: - NAV-06: tabs made with tabItem

/// Five tabs made the older way, with `tabItem` and `tag`. It works on every iOS the app runs on.
struct TabItemDemo: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selection = "shop"

    private let tabs: [(id: String, title: String, symbol: String)] = [
        ("shop", "Shop", "bag"), ("saved", "Saved", "heart"), ("orders", "Orders", "shippingbox"),
        ("stores", "Stores", "mappin.and.ellipse"), ("account", "Account", "person"),
    ]

    var body: some View {
        TabView(selection: $selection) {
            ForEach(tabs, id: \.id) { tab in
                page(tab.title)
                    .tabItem {
                        Label(tab.title, systemImage: tab.symbol)
                    }
                    .badge(tab.id == "saved" ? 3 : 0)
                    .tag(tab.id)
            }
        }
        .accessibilityIdentifier("NAV-06-old-screen")
    }

    private func page(_ title: String) -> some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Selected tab", value: selection)
                        .accessibilityIdentifier("NAV-06-old-selected")
                } footer: {
                    Text("Each tab is a view with a tabItem and a tag. Saved has a badge.")
                }
                Section("Rows to scroll") {
                    ForEach(1...40, id: \.self) { number in
                        Text("\(title) row \(number)")
                    }
                }
            }
            .navigationTitle(title)
            .toolbar {
                CloseCoverButton(id: "NAV-06-old") { dismiss() }
            }
            .screenName("catalog/NAV/NAV-06-old/\(title)")
        }
    }
}

// MARK: - NAV-17

/// Tabs, two of them in sections, with the style that lets an iPad show them as a sidebar.
@available(iOS 18, *)
struct AdaptableTabsDemo: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                page("Home")
            }
            Tab("New in", systemImage: "sparkles") {
                page("New in")
            }
            TabSection("Collections") {
                Tab("Outerwear", systemImage: "cloud.rain") {
                    page("Outerwear")
                }
                Tab("Knitwear", systemImage: "scribble.variable") {
                    page("Knitwear")
                }
            }
            TabSection("Account") {
                // Five tabs in all. With a sixth, an iPhone puts the last ones behind a "More"
                // tab: a list the system owns, whose screens get a second navigation bar.
                Tab("Orders", systemImage: "shippingbox") {
                    page("Orders")
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .accessibilityIdentifier("NAV-17-tabs-screen")
    }

    private func page(_ title: String) -> some View {
        NavigationStack {
            List {
                Section {
                    Text("Home and New in are tabs of their own. The other three belong to two sections, Collections and Account, which a sidebar shows as headings. An iPhone shows all five in one tab bar.")
                        .foregroundStyle(.secondary)
                }
                Section("Rows") {
                    ForEach(1...12, id: \.self) { number in
                        Text("\(title) row \(number)")
                    }
                }
            }
            .navigationTitle(title)
            .toolbar {
                CloseCoverButton(id: "NAV-17-tabs") { dismiss() }
            }
            .screenName("catalog/NAV/NAV-17-tabs/\(title)")
        }
    }
}

// MARK: - NAV-18

/// A split view of two or three columns: departments, the items of one, and one item.
struct SplitViewDemo: View {
    let threeColumns: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var visibility = NavigationSplitViewVisibility.all
    @State private var department: String?
    @State private var item: String?
    @State private var prominentDetail = false

    private let departments = [
        "Outerwear": ["Wool coat", "Rain jacket", "Quilted vest"],
        "Knitwear": ["Merino jumper", "Cashmere scarf"],
        "Shoes": ["Leather boots", "Canvas sneakers", "Suede loafers"],
    ]

    private var id: String { threeColumns ? "NAV-18-three" : "NAV-18-two" }

    var body: some View {
        Group {
            if prominentDetail {
                split.navigationSplitViewStyle(.prominentDetail)
            } else {
                split.navigationSplitViewStyle(.balanced)
            }
        }
        .accessibilityIdentifier("\(id)-screen")
        .screenName("catalog/NAV/\(id)")
    }

    @ViewBuilder
    private var split: some View {
        if threeColumns {
            NavigationSplitView(columnVisibility: $visibility) {
                sidebar
            } content: {
                items
            } detail: {
                detail(item, prompt: "Pick an item")
            }
        } else {
            NavigationSplitView(columnVisibility: $visibility) {
                sidebar
            } detail: {
                detail(department, prompt: "Pick a department")
            }
        }
    }

    private var sidebar: some View {
        List(selection: $department) {
            Section {
                ForEach(departments.keys.sorted(), id: \.self) { name in
                    Text(name)
                }
            } footer: {
                Text("The first column: a list with a selection. The style switch below only shows in a wide window.")
            }
            Section {
                Toggle("Prominent detail style", isOn: $prominentDetail)
                    .selectionDisabled()
            }
        }
        .navigationTitle("Departments")
        .navigationSplitViewColumnWidth(min: 200, ideal: 260, max: 320)
        .toolbar {
            CloseCoverButton(id: id) { dismiss() }
        }
    }

    private var items: some View {
        List(departments[department ?? ""] ?? [], id: \.self, selection: $item) { name in
            Text(name)
        }
        .overlay {
            if department == nil {
                ContentUnavailableView("Pick a department", systemImage: "sidebar.leading")
            }
        }
        .navigationTitle(department ?? "Items")
        .navigationSplitViewColumnWidth(ideal: 260)
    }

    private func detail(_ name: String?, prompt: String) -> some View {
        Group {
            if let name {
                VStack(spacing: 12) {
                    Image(systemName: "tag")
                        .font(.largeTitle)
                        .foregroundStyle(Theme.accent)
                    Text(name)
                        .appFont(.headlineSmall)
                        .foregroundStyle(Theme.onSurface)
                    Readout("the detail column")
                }
                .navigationTitle(name)
                .navigationBarTitleDisplayMode(.inline)
                .accessibilityIdentifier("\(id)-detail")
            } else {
                ContentUnavailableView(prompt, systemImage: "hand.tap")
            }
        }
    }
}

// MARK: - NAV-19

/// Two tabs, each with a navigation stack and a path of its own. A path is a list of numbers,
/// one for each screen above the root.
struct StackDemo: View {
    @Environment(\.dismiss) private var dismiss
    @State private var tab = "first"
    @State private var first: [Int] = []
    @State private var second: [Int] = []

    var body: some View {
        TabView(selection: $tab) {
            stack("First", path: $first)
                .tabItem {
                    Label("First stack", systemImage: "1.square")
                }
                .tag("first")
            stack("Second", path: $second)
                .tabItem {
                    Label("Second stack", systemImage: "2.square")
                }
                .tag("second")
        }
        .accessibilityIdentifier("NAV-19-stacks-screen")
    }

    private func stack(_ name: String, path: Binding<[Int]>) -> some View {
        NavigationStack(path: path) {
            StackPage(name: name, level: 0, path: path) { dismiss() }
                .navigationDestination(for: Int.self) { level in
                    StackPage(name: name, level: level, path: path) { dismiss() }
                }
        }
    }
}

private struct StackPage: View {
    let name: String
    /// 0 for the root of the stack.
    let level: Int
    @Binding var path: [Int]
    let close: () -> Void

    var body: some View {
        List {
            Section {
                LabeledContent("This screen", value: level == 0 ? "the root" : "screen \(level)")
                LabeledContent("Path", value: path.isEmpty ? "empty" : path.map(String.init).joined(separator: " › "))
                    .accessibilityIdentifier("NAV-19-path")
            } footer: {
                Text("The other tab keeps its own path while this one changes.")
            }
            Section("Go forward") {
                NavigationLink("Push with NavigationLink(value:)", value: level + 1)
                    .accessibilityIdentifier("NAV-19-link")
                Button("Push by adding to the path") {
                    path.append(level + 1)
                }
                .accessibilityIdentifier("NAV-19-push")
                Button("Deep link: set the path to 1 › 2 › 3") {
                    path = [1, 2, 3]
                }
                .accessibilityIdentifier("NAV-19-deep-link")
            }
            Section("Go back") {
                Button("Pop") {
                    path.removeLast()
                }
                .disabled(path.isEmpty)
                .accessibilityIdentifier("NAV-19-pop")
                Button("Pop to the root") {
                    path.removeAll()
                }
                .disabled(path.isEmpty)
                .accessibilityIdentifier("NAV-19-root")
                Button("Replace this screen with screen \(level + 10)") {
                    path[path.count - 1] = level + 10
                }
                .disabled(path.isEmpty)
                .accessibilityIdentifier("NAV-19-replace")
            }
        }
        .navigationTitle(level == 0 ? "\(name) stack" : "Screen \(level)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            CloseCoverButton(id: "NAV-19-stacks", close: close)
        }
        .screenName("catalog/NAV/NAV-19/\(name.lowercased())/\(level)")
    }
}

// MARK: - NAV-51

/// `NavigationView`, with a link that a Boolean binding opens.
struct OldNavigationDemo: View {
    @Environment(\.dismiss) private var dismiss
    @State private var active = false

    var body: some View {
        NavigationView {
            List {
                Section {
                    oldLink(OldLinks(), isActive: $active)
                        .accessibilityIdentifier("NAV-51-link")
                    Button("Open it by setting the binding") {
                        active = true
                    }
                    .accessibilityIdentifier("NAV-51-set")
                    LabeledContent("isActive", value: active ? "true" : "false")
                        .accessibilityIdentifier("NAV-51-active")
                } footer: {
                    Text("There is no path here. Each link keeps a Boolean of its own that says whether its screen is open.")
                }
                Section {
                    NavigationLink("A link with its screen inside it") {
                        Text("The screen was written inside the link.")
                            .navigationTitle("Second screen")
                    }
                    .accessibilityIdentifier("NAV-51-plain")
                }
            }
            .navigationTitle("NavigationView")
            .toolbar {
                CloseCoverButton(id: "NAV-51-old") { dismiss() }
            }
        }
        .navigationViewStyle(.stack)
        .accessibilityIdentifier("NAV-51-old-screen")
        .screenName("catalog/NAV/NAV-51-old")
    }
}

/// The deprecated link is reached through a protocol. A requirement that is not deprecated
/// can be met by a method that is, so the row can show the old API and the build stays free
/// of warnings.
private protocol DeprecatedLinks {
    associatedtype Link: View
    @MainActor func link(isActive: Binding<Bool>) -> Link
}

private struct OldLinks: DeprecatedLinks {
    @available(iOS, deprecated: 16.0, message: "Shown on purpose in catalog row NAV-51.")
    func link(isActive: Binding<Bool>) -> some View {
        NavigationLink("NavigationLink(isActive:)", isActive: isActive) {
            Text("This screen is open while isActive is true.")
                .navigationTitle("Opened by a binding")
        }
    }
}

private func oldLink<Links: DeprecatedLinks>(_ links: Links, isActive: Binding<Bool>) -> Links.Link {
    links.link(isActive: isActive)
}

// MARK: - NAV-21

/// Presents a UIKit view controller over whatever the app shows, the way UIKit code does it:
/// by asking the top view controller of the window.
enum UIKitScreen {
    static func present() {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard var top = scenes.first(where: { $0.activationState == .foregroundActive })?.keyWindow?.rootViewController else {
            return
        }
        while let presented = top.presentedViewController {
            top = presented
        }
        top.present(UINavigationController(rootViewController: PlainViewController(depth: 1)), animated: true)
    }
}

/// A screen with no SwiftUI in it: a label and two buttons.
private final class PlainViewController: UIViewController {
    private let depth: Int

    init(depth: Int) {
        self.depth = depth
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("PlainViewController is made in code only")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = depth == 1 ? "A UIKit screen" : "UIKit screen \(depth)"
        view.backgroundColor = .systemBackground
        view.accessibilityIdentifier = "NAV-21-screen"

        let label = UILabel()
        label.text = "This screen is a UIViewController in a UINavigationController. UIKit presented it and UIKit will push the next one."
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textAlignment = .center

        let push = UIButton(configuration: .bordered(), primaryAction: UIAction(title: "Push another UIKit screen") { [weak self] _ in
            guard let self else { return }
            navigationController?.pushViewController(PlainViewController(depth: depth + 1), animated: true)
        })
        push.accessibilityIdentifier = "NAV-21-push"

        let stack = UIStackView(arrangedSubviews: [label, push])
        stack.axis = .vertical
        stack.spacing = 20
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
        ])

        let close = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        close.accessibilityIdentifier = "NAV-21-close"
        navigationItem.rightBarButtonItem = close
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Recording.setScreenName("catalog/NAV/NAV-21-uikit/\(depth)")
    }
}
