import UIKit

/// Row NAV-U01: a navigation bar, a toolbar and a tab bar placed in the row like any other view,
/// with no controller that owns them. An app that draws its own header or footer does this.
/// The recorder meets the bars in the middle of a page, not at the edges of a screen.
final class UKNAVStandaloneBars: UIView, UINavigationBarDelegate, UITabBarDelegate {
    private let navigationBar = UINavigationBar()
    private let toolbar = UIToolbar()
    private let tabBar = UITabBar()
    private let readout = UKReadout()
    private var depth = 1
    private var tool = "none"
    private var tab = "Shop"

    init() {
        super.init(frame: .zero)

        // The navigation bar holds a stack of items, as a navigation controller's bar does:
        // pushItem adds one, and its back button pops it.
        navigationBar.delegate = self
        navigationBar.accessibilityIdentifier = "NAV-U01-navigation-bar"
        navigationBar.pushItem(item(depth: 1), animated: false)
        let push = ukButton("Push an item", id: "NAV-U01-push") { [weak self] in self?.push() }
        let pop = ukButton("Pop it", id: "NAV-U01-pop") { [weak self] in self?.pop() }

        toolbar.accessibilityIdentifier = "NAV-U01-toolbar"
        toolbar.items = [
            toolItem("Filter", symbol: "line.3.horizontal.decrease", id: "NAV-U01-filter"),
            .flexibleSpace(),
            toolItem("Sort", symbol: nil, id: "NAV-U01-sort"),
            .flexibleSpace(),
            toolItem("Share", symbol: "square.and.arrow.up", id: "NAV-U01-share"),
        ]

        tabBar.delegate = self
        tabBar.accessibilityIdentifier = "NAV-U01-tab-bar"
        let tabs = [("Shop", "bag"), ("Saved", "heart"), ("Orders", "shippingbox"), ("Account", "person")]
        tabBar.items = tabs.enumerated().map { index, tab in
            let item = UITabBarItem(title: tab.0, image: UIImage(systemName: tab.1), tag: index)
            item.accessibilityIdentifier = "NAV-U01-tab-\(tab.0.lowercased())"
            if tab.0 == "Saved" { item.badgeValue = "2" }
            return item
        }
        tabBar.selectedItem = tabBar.items?.first

        let column = UIStackView([
            UKCaption("UINavigationBar with two items pushed with pushItem"),
            navigationBar,
            UKOVLFlowRow([push, pop]),
            UKCaption("UIToolbar with image items, a text item and flexible spaces"),
            toolbar,
            UKCaption("UITabBar with a selected item and a badge"),
            tabBar,
            readout,
        ], spacing: 10)
        column.setCustomSpacing(16, after: column.arrangedSubviews[2])
        column.setCustomSpacing(16, after: toolbar)
        addSubview(column)
        column.pin(to: self)
        navigationBar.pushItem(item(depth: 2), animated: false)
        depth = 2
        report()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    private func item(depth: Int) -> UINavigationItem {
        let item = UINavigationItem(title: depth == 1 ? "Orders" : "Order \(depth - 1)")
        if depth == 1 {
            item.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "plus"), primaryAction: UIAction { [weak self] _ in self?.push() })
            item.rightBarButtonItem?.accessibilityLabel = "Add"
        } else {
            item.rightBarButtonItem = UIBarButtonItem(title: "Edit", primaryAction: UIAction { _ in })
        }
        return item
    }

    private func toolItem(_ title: String, symbol: String?, id: String) -> UIBarButtonItem {
        let action = UIAction { [weak self] _ in
            self?.tool = title
            self?.report()
        }
        let item = symbol.map { UIBarButtonItem(image: UIImage(systemName: $0), primaryAction: action) } ?? UIBarButtonItem(title: title, primaryAction: action)
        item.accessibilityLabel = title
        item.accessibilityIdentifier = id
        return item
    }

    private func push() {
        depth += 1
        navigationBar.pushItem(item(depth: depth), animated: true)
        report()
    }

    private func pop() {
        guard (navigationBar.items?.count ?? 0) > 1 else { return }
        navigationBar.popItem(animated: true)
    }

    private func report() {
        let titles = (navigationBar.items ?? []).compactMap(\.title).joined(separator: " › ")
        readout.text = "items: \(titles)\nlast tool: \(tool) · tab: \(tab)"
    }

    /// The bar's own back button pops an item too; the delegate hears of it.
    func navigationBar(_ navigationBar: UINavigationBar, didPop item: UINavigationItem) {
        depth = max(1, (navigationBar.items?.count ?? 1))
        report()
    }

    func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
        tab = item.title ?? ""
        report()
    }
}
