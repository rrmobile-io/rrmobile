import UIKit

/// The UIKit catalog's section "Navigation and bars" (NAV): the bars around a screen and the
/// ways from one screen to the next. Navigation bars with their titles and items, bars that
/// react to scrolling, toolbars, tab bars, split views, stacks, transitions, a SwiftUI screen on
/// the UIKit stack, the old way of styling a bar, the roles of bar items in a sheet, bars placed
/// on their own, and a flow from a storyboard.
///
/// Rows NAV-01 to NAV-52 mirror the SwiftUI section's rows; NAV-U01 and NAV-U02 are UIKit only.
/// Most rows need a navigation bar or the whole window, so they open a screen of their own
/// (pushed on the UIKit side's stack) or a cover (a navigation controller, a tab bar controller
/// or a split view of its own, presented over the window). The recorder sees each screen change.
final class UKNavigationSectionController: UKSectionController, UKCatalogSection {
    static let code = "NAV"
    static let title = "Navigation and bars"
    static let elementCount = 15
    static let built = true

    static var demos: [String: () -> UIViewController] {
        [
            "NAV-01-bar": { UKNAVBarController() },
            "NAV-02-menu": { UKNAVTitleMenuController() },
            "NAV-02-principal": { UKNAVTitleViewController() },
            "NAV-03-bars": { UKNAVReactingBarsController() },
            "NAV-04-overflow": { UKNAVOverflowController() },
            "NAV-05-bottom": { UKNAVBottomBarController() },
            "NAV-20-zoom": { UKNAVZoomController() },
            "NAV-21-swiftui": { UKNAVHostingController() },
            "NAV-U02-flow": { UKNAVFlowStartController.make() },
        ]
    }

    private let rolesReadout = UKReadout("last button: none")

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    override func buildRows() {
        add(navigationBarRow())
        add(titlesRow())
        add(reactingBarsRow())
        add(overflowRow())
        add(bottomBarRow())
        add(tabBarsRow())
        add(sidebarTabsRow())
        add(splitViewsRow())
        add(stacksRow())
        add(transitionsRow())
        add(hostingRow())
        add(oldNavigationRow())
        add(sheetRolesRow())
        add(standaloneBarsRow())
        add(storyboardFlowRow())
    }

    /// A button that opens a cover: a screen that needs the whole window. The cover takes the
    /// catalog's blue, which a controller presented over the window does not get by itself.
    private func cover(_ title: String, id: String, make: @escaping () -> UIViewController) -> UKCoverButton {
        UKCoverButton(title, id: id) { make().ukOVLPresentedInCatalog() }
    }

    // MARK: - NAV-01

    /// The navigation bar of a screen of its own: what the recorder reads as the screen's title,
    /// its bar items and its back button.
    private func navigationBarRow() -> UKElementRow {
        UKElementRow(id: "NAV-01", title: "The navigation bar")
            .add(UKDemoLink("A title, inline or large, with bar items", id: "NAV-01-bar"), fullWidth: true)
    }

    // MARK: - NAV-02

    /// Titles that are more than a string: a menu behind the title, a subtitle, a prompt and a
    /// view of the app's own, which the recorder must take from the bar's view tree.
    private func titlesRow() -> UKElementRow {
        let row = UKElementRow(id: "NAV-02", title: "Titles with more in them")
        row.add(UIStackView([
            UKDemoLink("A title with a menu, and a subtitle", id: "NAV-02-menu"),
            UKDemoLink("A view of the app's own as the title", id: "NAV-02-principal"),
        ], spacing: 8), fullWidth: true)
        return row
    }

    // MARK: - NAV-03

    /// Bars that change as the page scrolls: their background, their size and whether they show.
    /// A recording of a scroll must show the bar change with it.
    private func reactingBarsRow() -> UKElementRow {
        let row = UKElementRow(id: "NAV-03", title: "Bars that react to scrolling")
        row.add(UKDemoLink("The bar's background, and a bar that hides", id: "NAV-03-bars"), fullWidth: true)
        row.caption("tabBarMinimizeBehavior: the tab bar shrinks while the list scrolls down")
        if #available(iOS 26, *) {
            row.add(cover("Open a tab bar that minimizes", id: "NAV-03-tabs") { UKNAVTabsController(variant: .minimizing) })
        } else {
            row.add(UKNeedsNewerSystem(version: "26"))
        }
        return row
    }

    // MARK: - NAV-04

    /// More bar items than the bar has room for. Items that fold into a menu are not in the
    /// view tree until the menu opens.
    private func overflowRow() -> UKElementRow {
        UKElementRow(id: "NAV-04", title: "Toolbar items that overflow")
            .add(UKDemoLink("A group, a spacer and a menu of secondary actions", id: "NAV-04-overflow"), fullWidth: true)
    }

    // MARK: - NAV-05

    /// The bottom bar: the navigation controller's toolbar, and a view the tab bar keeps above it.
    private func bottomBarRow() -> UKElementRow {
        let row = UKElementRow(id: "NAV-05", title: "The bottom bar")
        row.add(UKDemoLink("Toolbar items in the bottom bar", id: "NAV-05-bottom"), fullWidth: true)
        row.caption("bottomAccessory: a view the system keeps above the tab bar")
        if #available(iOS 26, *) {
            row.add(cover("Open tabs with a bottom accessory", id: "NAV-05-tabs") { UKNAVTabsController(variant: .accessory) })
        } else {
            row.add(UKNeedsNewerSystem(version: "26"))
        }
        return row
    }

    // MARK: - NAV-06

    /// Tab bars, made the old way with tab bar items and the new way with `UITab`. The More tab
    /// is a list the system builds for the tabs that do not fit.
    private func tabBarsRow() -> UKElementRow {
        let row = UKElementRow(id: "NAV-06", title: "TabView with a tab bar")
        row.caption("Seven tabs made with tabBarItem, one with a badge: an iPhone adds the More tab")
        row.add(cover("Open tabs made with tabBarItem", id: "NAV-06-old") { UKNAVClassicTabsController() })
        row.caption("Four tabs made with UITab, two with badges, and a search tab the system sets apart")
        if #available(iOS 18, *) {
            row.add(cover("Open tabs made with UITab", id: "NAV-06-tabs") { UKNAVTabsController(variant: .plain) })
        } else {
            row.add(UKNeedsNewerSystem(version: "18"))
        }
        return row
    }

    // MARK: - NAV-17

    /// Tabs that a wide window shows as a sidebar, with groups that only the sidebar shows.
    private func sidebarTabsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "NAV-17",
            title: "A tab view that becomes a sidebar",
            note: "On an iPad the tabs sit at the top and can turn into a sidebar that shows the two groups. On an iPhone the same controller is a tab bar, and the groups do not show."
        )
        if #available(iOS 18, *) {
            row.add(cover("Open the adaptable tabs", id: "NAV-17-tabs") { UKNAVSidebarTabsController() })
        } else {
            row.add(UKNeedsNewerSystem(version: "18"))
        }
        return row
    }

    // MARK: - NAV-18

    /// Split views. Their columns are side by side or one stack, as the window's width says.
    private func splitViewsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "NAV-18",
            title: "NavigationSplitView",
            note: "The columns sit side by side in a wide window. On an iPhone they collapse into one stack: picking a row pushes the next column. From iOS 26 the detail's info button opens the inspector column."
        )
        row.add(UKOVLFlowRow([
            cover("Two columns", id: "NAV-18-two") { UKNAVSplitController(threeColumns: false) },
            cover("Three columns", id: "NAV-18-three") { UKNAVSplitController(threeColumns: true) },
        ]), fullWidth: true)
        return row
    }

    // MARK: - NAV-19

    /// Every way to move through a stack. The recorder sees screens come and go, half-way
    /// through an edge swipe too.
    private func stacksRow() -> UKElementRow {
        UKElementRow(
            id: "NAV-19",
            title: "Screen navigation",
            note: "Two tabs, each with a navigation controller of its own. Every screen can push, pop, pop to the root, replace itself, follow a deep link, and present a screen and dismiss it."
        )
        .add(cover("Open the two stacks", id: "NAV-19-stacks") { UKNAVStacksController() })
    }

    // MARK: - NAV-20

    /// Transitions between screens: the zoom, an animation of the app's own, and a cover.
    /// During a transition both screens are on screen.
    private func transitionsRow() -> UKElementRow {
        let row = UKElementRow(
            id: "NAV-20",
            title: "Navigation transitions",
            note: "For the push held half-way, drag from the leading edge of any pushed screen and stop: both screens are on screen."
        )
        row.add(UKDemoLink("A photo that zooms into its screen", id: "NAV-20-zoom"), fullWidth: true)
        row.caption("UIViewControllerAnimatedTransitioning: a push with an animation of the app's own")
        row.add(cover("Open a stack with its own transition", id: "NAV-20-custom") { UKNAVCustomTransitionController() })
        row.caption("modalPresentationStyle fullScreen: a screen that slides up over the whole app")
        row.add(cover("Open a full screen cover", id: "NAV-20-cover") { UKNAVPlainCover() })
        return row
    }

    // MARK: - NAV-21

    /// A screen that UIKit pushes but SwiftUI draws. The recorder's toolkit changes while it shows.
    private func hostingRow() -> UKElementRow {
        UKElementRow(
            id: "NAV-21",
            title: "A screen UIKit does not own",
            note: "A SwiftUI view in a UIHostingController, pushed on the UIKit stack. UIKit draws the bar; SwiftUI draws the page."
        )
        .add(UKDemoLink("Push a SwiftUI screen", id: "NAV-21-swiftui"), fullWidth: true)
    }

    // MARK: - NAV-51

    /// A bar styled the way apps did before iOS 13, which old apps still do.
    private func oldNavigationRow() -> UKElementRow {
        UKElementRow(
            id: "NAV-51",
            title: "NavigationView (deprecated)",
            note: "Before iOS 13 a bar was styled with barTintColor, a background image and a shadow image, set on the bar itself. Older apps still do it; UINavigationBarAppearance replaced it."
        )
        .add(cover("Open a bar styled the old way", id: "NAV-51-old") { UKNAVOldStyleController() })
    }

    // MARK: - NAV-52

    /// The bar items of a sheet, each with a role the system draws: Cancel, Save and a red Discard.
    private func sheetRolesRow() -> UKElementRow {
        let row = UKElementRow(
            id: "NAV-52",
            title: "Toolbar roles in a sheet",
            note: "Cancel and Save are system items: the system chooses their words and their look. Discard is red because the app says so."
        )
        let open = ukButton("Open the sheet", id: "NAV-52-open") { [weak self] in
            guard let self else { return }
            ukOVLPresent(UKNAVRolesSheet { [weak self] answer in
                self?.rolesReadout.text = "last button: \(answer)"
            })
        }
        row.add(open)
        row.add(rolesReadout)
        return row
    }

    // MARK: - NAV-U01

    /// Bars with no controller that owns them.
    private func standaloneBarsRow() -> UKElementRow {
        UKElementRow(
            id: "NAV-U01",
            title: "Bars on their own",
            note: "A navigation bar, a toolbar and a tab bar placed in the row like any other view, with no navigation or tab bar controller behind them."
        )
        .add(UKNAVStandaloneBars(), fullWidth: true)
    }

    // MARK: - NAV-U02

    /// Screens from a storyboard, joined by segues.
    private func storyboardFlowRow() -> UKElementRow {
        UKElementRow(
            id: "NAV-U02",
            title: "A flow from a storyboard",
            note: "Three screens from UKNAVFlow.storyboard: a show segue, a present-modally segue and unwind segues back to the first."
        )
        .add(UKDemoLink("Open the flow", id: "NAV-U02-flow"), fullWidth: true)
    }
}
