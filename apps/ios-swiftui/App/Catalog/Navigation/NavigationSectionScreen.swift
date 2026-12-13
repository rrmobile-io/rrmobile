import SwiftUI

/// Catalog section NAV: navigation bars, tab bars and the ways to move between screens.
/// Rows NAV-01 to NAV-21 are shared with Android; NAV-51 and NAV-52 exist in SwiftUI only.
///
/// Almost nothing here fits in a row. A row that shows a bar opens a screen on the app's own
/// stack (NavigationBarDemos.swift). A row that shows a tab view, a split view or a stack of
/// its own opens a cover over the whole app (NavigationCovers.swift), because none of those
/// can be pushed onto a navigation stack.
struct NavigationSectionScreen: View {
    var body: some View {
        SectionPage(title: "Navigation and bars", code: "NAV") {
            NavigationBars()
            RichTitles()
            ReactingBars()
            OverflowingItems()
            BottomBars()
            TabBars()
            AdaptableTabs()
            SplitViews()
            ScreenNavigation()
            Transitions()
            ForeignScreens()
            OldNavigation()
            SheetToolbars()
        }
    }
}

// MARK: - NAV-01

private struct NavigationBars: View {
    var body: some View {
        Element(id: "NAV-01", title: "The navigation bar") {
            DemoLink("A title, inline or large, with bar items", id: "NAV-01-bar")
        }
    }
}

// MARK: - NAV-02

private struct RichTitles: View {
    var body: some View {
        Element(id: "NAV-02", title: "Titles with more in them") {
            VStack(spacing: 8) {
                DemoLink("A title with a menu, and a subtitle", id: "NAV-02-menu")
                DemoLink("A view of the app's own as the title", id: "NAV-02-principal")
            }
        }
    }
}

// MARK: - NAV-03

private struct ReactingBars: View {
    var body: some View {
        Element(id: "NAV-03", title: "Bars that react to scrolling") {
            DemoLink("The bar's background, and a bar that hides", id: "NAV-03-bars")
            Caption("tabBarMinimizeBehavior: the tab bar shrinks while the list scrolls down")
            if #available(iOS 26, *) {
                CoverButton("Open a tab bar that minimizes", id: "NAV-03-tabs") {
                    TabsDemo(variant: .minimizing)
                }
            } else {
                NeedsNewerSystem(version: "26")
            }
        }
    }
}

// MARK: - NAV-04

private struct OverflowingItems: View {
    var body: some View {
        Element(id: "NAV-04", title: "Toolbar items that overflow") {
            DemoLink("A group, a spacer and a menu of secondary actions", id: "NAV-04-overflow")
        }
    }
}

// MARK: - NAV-05

private struct BottomBars: View {
    var body: some View {
        Element(id: "NAV-05", title: "The bottom bar") {
            DemoLink("Toolbar items in the bottom bar", id: "NAV-05-bottom")
            Caption("tabViewBottomAccessory: a view the system keeps above the tab bar")
            if #available(iOS 26, *) {
                CoverButton("Open tabs with a bottom accessory", id: "NAV-05-tabs") {
                    TabsDemo(variant: .accessory)
                }
            } else {
                NeedsNewerSystem(version: "26")
            }
        }
    }
}

// MARK: - NAV-06

private struct TabBars: View {
    var body: some View {
        Element(id: "NAV-06", title: "TabView with a tab bar") {
            Caption("Five tabs made with tabItem, one with a badge")
            CoverButton("Open tabs made with tabItem", id: "NAV-06-old") {
                TabItemDemo()
            }
            Caption("Four tabs made with Tab, and a search tab the system sets apart")
            if #available(iOS 18, *) {
                CoverButton("Open tabs made with Tab", id: "NAV-06-tabs") {
                    TabsDemo(variant: .plain)
                }
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

// MARK: - NAV-17

private struct AdaptableTabs: View {
    var body: some View {
        Element(
            id: "NAV-17",
            title: "A tab view that becomes a sidebar",
            note: "On an iPad the tabs sit at the top and can turn into a sidebar that shows the two sections. On an iPhone the same view is a tab bar, and the sections do not show."
        ) {
            if #available(iOS 18, *) {
                CoverButton("Open the adaptable tabs", id: "NAV-17-tabs") {
                    AdaptableTabsDemo()
                }
            } else {
                NeedsNewerSystem(version: "18")
            }
        }
    }
}

// MARK: - NAV-18

private struct SplitViews: View {
    var body: some View {
        Element(
            id: "NAV-18",
            title: "NavigationSplitView",
            note: "The columns sit side by side in a wide window. On an iPhone they collapse into one stack: picking a row pushes the next column."
        ) {
            FlowLayout(spacing: 8) {
                CoverButton("Two columns", id: "NAV-18-two") {
                    SplitViewDemo(threeColumns: false)
                }
                CoverButton("Three columns", id: "NAV-18-three") {
                    SplitViewDemo(threeColumns: true)
                }
            }
        }
    }
}

// MARK: - NAV-19

private struct ScreenNavigation: View {
    var body: some View {
        Element(
            id: "NAV-19",
            title: "Screen navigation",
            note: "Two tabs, each with a NavigationStack and a path of its own. Every screen can push, pop, pop to the root, replace itself and follow a deep link."
        ) {
            CoverButton("Open the two stacks", id: "NAV-19-stacks") {
                StackDemo()
            }
        }
    }
}

// MARK: - NAV-20

private struct Transitions: View {
    var body: some View {
        Element(
            id: "NAV-20",
            title: "Navigation transitions",
            note: "For the push held half-way, drag from the leading edge of any pushed screen and stop: both screens are on screen."
        ) {
            DemoLink("A photo that zooms into its screen", id: "NAV-20-zoom")
            Caption("fullScreenCover: a screen that slides up over the whole app")
            CoverButton("Open a full screen cover", id: "NAV-20-cover") {
                PlainCover()
            }
        }
    }
}

/// The simplest cover there is: a title and a button that closes it.
private struct PlainCover: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.portrait.and.arrow.forward")
                .font(.largeTitle)
                .foregroundStyle(Theme.onSurface)
            Text("A full screen cover")
                .appFont(.headlineSmall)
                .foregroundStyle(Theme.onSurface)
            Text("It has no navigation bar and no way back but its own button.")
                .appFont(.bodyMedium)
                .foregroundStyle(Theme.onSurfaceVariant)
                .multilineTextAlignment(.center)
            Button("Close") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("NAV-20-cover-close")
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .accessibilityIdentifier("NAV-20-cover-screen")
        .screenName("catalog/NAV/NAV-20-cover")
    }
}

// MARK: - NAV-21

private struct ForeignScreens: View {
    var body: some View {
        Element(
            id: "NAV-21",
            title: "A screen SwiftUI does not own",
            note: "A UIKit view controller, presented by UIKit over the app. SwiftUI's navigation knows nothing about it."
        ) {
            Button("Present a UIKit view controller") {
                UIKitScreen.present()
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("NAV-21-present")
        }
    }
}

// MARK: - NAV-51

private struct OldNavigation: View {
    var body: some View {
        Element(
            id: "NAV-51",
            title: "NavigationView (deprecated)",
            note: "NavigationView and NavigationLink(isActive:) gave way to NavigationStack in iOS 16. Older apps still use both."
        ) {
            CoverButton("Open a NavigationView", id: "NAV-51-old") {
                OldNavigationDemo()
            }
        }
    }
}

// MARK: - NAV-52

private struct SheetToolbars: View {
    @State private var shown = false
    @State private var result = "none"

    var body: some View {
        Element(
            id: "NAV-52",
            title: "Toolbar roles in a sheet",
            note: "The buttons say what they are for (confirm, cancel, destroy) and the system chooses their place and their look."
        ) {
            Button("Open the sheet") {
                shown = true
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("NAV-52-open")
            .sheet(isPresented: $shown) {
                RolesSheet(result: $result)
                    .catalogTint()
                    .appEnvironment()
            }
            Readout("last answer: \(result)")
        }
    }
}

private struct RolesSheet: View {
    @Binding var result: String

    @Environment(\.dismiss) private var dismiss
    @State private var standard = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Use as my standard address", isOn: $standard)
                } footer: {
                    Text("Cancel has the cancellationAction placement, Save has confirmationAction and Discard has destructiveAction.")
                }
                Section("toolbarRole") {
                    NavigationLink("A screen with the editor role") {
                        roleScreen("Editor role", note: "The editor role drops the title of the back button and moves the screen's title to the leading edge.")
                            .toolbarRole(.editor)
                    }
                    .accessibilityIdentifier("NAV-52-editor")
                    NavigationLink("A screen with the browser role") {
                        roleScreen("Browser role", note: "The browser role is for a screen that moves through content, such as files. On an iPhone it looks like the editor role.")
                            .toolbarRole(.browser)
                    }
                    .accessibilityIdentifier("NAV-52-browser")
                }
            }
            .navigationTitle("New address")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        close("Cancel")
                    }
                    .accessibilityIdentifier("NAV-52-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        close("Save")
                    }
                    .accessibilityIdentifier("NAV-52-save")
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Discard", role: .destructive) {
                        close("Discard")
                    }
                    // Under the page's own tint the destructive role is drawn in that tint.
                    .tint(.red)
                    .accessibilityIdentifier("NAV-52-discard")
                }
            }
        }
        .accessibilityIdentifier("NAV-52-sheet")
        .screenName("catalog/NAV/NAV-52-sheet")
    }

    private func close(_ answer: String) {
        result = answer
        dismiss()
    }

    private func roleScreen(_ title: String, note: String) -> some View {
        Form {
            Text(note)
            Button("Share", systemImage: "square.and.arrow.up") {}
        }
        .navigationTitle(title)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add", systemImage: "plus") {}
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Duplicate", systemImage: "plus.square.on.square") {}
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Move", systemImage: "folder") {}
            }
        }
    }
}
