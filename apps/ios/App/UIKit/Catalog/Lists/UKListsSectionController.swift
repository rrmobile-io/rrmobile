import UIKit

/// The UIKit catalog's section "Lists and scrolling" (SCR): table views, collection views and
/// plain scroll views, with the cells they reuse, the ways they scroll, and what moves with
/// the offset.
///
/// Rows SCR-01 to SCR-54 mirror the SwiftUI rows of the same IDs; SCR-U01 to SCR-U04 exist on
/// the UIKit side only. SCR-55 (Table) is left out: UIKit has no table with columns on iOS, and
/// SCR-04 covers a grid of cells. A table or collection view that sizes to its rows sits in a
/// `UKEmbedded`; one with more rows than a box can hold keeps its own scrolling in a
/// `UKScrollBox`, or opens as a screen. The rows are in the files beside this one, by kind.
final class UKListsSectionController: UKSectionController, UKCatalogSection {
    static let code = "SCR"
    static let title = "Lists and scrolling"
    static let elementCount = 22
    static let built = true

    static var demos: [String: () -> UIViewController] {
        [
            "SCR-01-list": { UKSCRThousandTableController() },
            "SCR-01-lazy": { UKSCRThousandListController() },
            "SCR-07-title": { UKSCRLargeTitleController() },
            "SCR-10-refresh": { UKSCRRefreshController() },
            "SCR-51-styles": { UKSCRStylesController() },
            "SCR-53-index": { UKSCRIndexController() },
            "SCR-54-edge": {
                if #available(iOS 26, *) {
                    UKSCREdgeController()
                } else {
                    UKSCRNewerSystemController(title: "Scroll edge effect", id: "SCR-54-edge", version: "26")
                }
            },
            "SCR-U04-table": { UKSCRTableController() },
            "SCR-U04-collection": { UKSCRCollectionController() },
        ]
    }

    /// Delegates and data sources that the rows' views hold weakly.
    private var kept: [AnyObject] = []

    required init() {
        super.init(title: Self.title, code: Self.code)
    }

    /// Keeps an object as long as the section: a scroll view's delegate, for one.
    func keep(_ object: AnyObject) {
        kept.append(object)
    }

    override func buildRows() {
        add(longLists())
        add(rowChanges())
        add(nestedScrolling())
        add(grids())
        add(plainScrollView())
        add(largeTitle())
        add(pagers())
        add(carousel())
        add(pullToRefresh())
        add(swipeActions())
        add(scrollIndicators())
        add(bounceAndFling())
        add(programmaticScroll())
        add(bothWays())
        add(listStyles())
        add(selectionAndEditing())
        add(trees())
        add(scrollEffects())
        add(zooming())
        add(supplementaryViews())
        add(customLayout())
        add(listControllers())
    }
}
