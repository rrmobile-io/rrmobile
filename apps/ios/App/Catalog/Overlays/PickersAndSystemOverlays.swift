import PhotosUI
import SwiftUI
import TipKit
import UniformTypeIdentifiers
import UserNotifications

// MARK: - OVL-08

/// Dates: the compact field that opens a calendar, the calendar itself, and many dates at once.
struct OverlayDatePickers: View {
    @State private var delivery = OverlayDates.today
    @State private var birthday = OverlayDates.today
    @State private var limited = OverlayDates.today
    @State private var many: Set<DateComponents> = []

    var body: some View {
        Element(id: "OVL-08", title: "DatePicker for dates") {
            Caption("Compact: the date opens a calendar in a popup")
            DatePicker("Delivery date", selection: $delivery, displayedComponents: .date)
                .datePickerStyle(.compact)
                .accessibilityIdentifier("OVL-08-compact")
            Caption("With a limit: today and the 30 days after it")
            DatePicker("Pick-up date", selection: $limited, in: OverlayDates.today...OverlayDates.inThirtyDays, displayedComponents: .date)
                .accessibilityIdentifier("OVL-08-limited")
            Caption("Graphical: the calendar is in the page")
            DatePicker("Birthday", selection: $birthday, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .accessibilityIdentifier("OVL-08-graphical")
            Readout("picked: \(birthday.formatted(date: .abbreviated, time: .omitted))")
            Caption("MultiDatePicker: every tap adds or removes a day")
            MultiDatePicker("Days away", selection: $many)
                .accessibilityIdentifier("OVL-08-multi")
            Readout("days picked: \(many.count)")
        }
    }
}

private enum OverlayDates {
    static let today = Calendar.current.startOfDay(for: .now)
    static let inThirtyDays = Calendar.current.date(byAdding: .day, value: 30, to: today) ?? today
}

// MARK: - OVL-09

struct OverlayTimePickers: View {
    @State private var time = Calendar.current.date(bySettingHour: 9, minute: 30, second: 0, of: .now) ?? .now
    @State private var both = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: .now) ?? .now

    var body: some View {
        Element(id: "OVL-09", title: "DatePicker for times") {
            DatePicker("Delivery time", selection: $time, displayedComponents: .hourAndMinute)
                .accessibilityIdentifier("OVL-09-time")
            DatePicker("Date and time", selection: $both)
                .accessibilityIdentifier("OVL-09-both")
            Readout("time: \(time.formatted(date: .omitted, time: .shortened))")
        }
    }
}

// MARK: - OVL-10

struct OverlayWheels: View {
    @State private var date = OverlayDates.today
    @State private var size = "M"

    private let sizes = ["XS", "S", "M", "L", "XL", "XXL"]

    var body: some View {
        Element(id: "OVL-10", title: "Wheels") {
            Caption("datePickerStyle(.wheel)")
            DatePicker("Date", selection: $date, displayedComponents: .date)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("OVL-10-date")
            Caption("pickerStyle(.wheel)")
            Picker("Size", selection: $size) {
                ForEach(sizes, id: \.self) { size in
                    Text(size).tag(size)
                }
            }
            .pickerStyle(.wheel)
            .frame(height: 130)
            .accessibilityIdentifier("OVL-10-size")
            Readout("size: \(size)")
        }
    }
}

// MARK: - OVL-11

/// One tip. `round` is part of its identity, so a new round is a tip the user has not seen.
private nonisolated struct SavedItemsTip: Tip {
    let place: String
    let round: Int

    var id: String { "catalog-saved-\(place)-\(round)" }

    var title: Text { Text("Save it for later") }

    var message: Text? { Text("Tap the heart to keep a product in your saved items.") }

    var image: Image? { Image(systemName: "heart") }
}

private enum CatalogTips {
    private static var ready = false

    /// Sets TipKit up once, with a clean store and no waiting time between two tips.
    static func prepare() {
        guard !ready else { return }
        ready = true
        try? Tips.resetDatastore()
        try? Tips.configure([.displayFrequency(.immediate)])
    }
}

struct OverlayTips: View {
    @State private var round = 0
    @State private var popoverArmed = false
    @State private var prepared = false

    var body: some View {
        Element(
            id: "OVL-11",
            title: "Tips",
            note: "TipKit shows a tip until its close button is tapped. \"New tips\" makes two tips nobody has closed yet."
        ) {
            if prepared {
                Caption("TipView: a tip in the page")
                TipView(SavedItemsTip(place: "inline", round: round), arrowEdge: .bottom)
                    .accessibilityIdentifier("OVL-11-inline")
                Caption("popoverTip: a tip that points at a button")
                Button("Saved items", systemImage: "heart") {
                    popoverArmed = true
                }
                .buttonStyle(.bordered)
                .modifier(PopoverTip(tip: SavedItemsTip(place: "popover", round: round), armed: popoverArmed))
                .accessibilityIdentifier("OVL-11-anchor")
                Button("New tips") {
                    popoverArmed = false
                    round += 1
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("OVL-11-reset")
            }
        }
        .task {
            CatalogTips.prepare()
            prepared = true
        }
    }
}

/// The popover tip opens by itself as soon as its view is on screen, so it is added only
/// after the button was tapped.
private struct PopoverTip: ViewModifier {
    let tip: SavedItemsTip
    let armed: Bool

    func body(content: Content) -> some View {
        if armed {
            content.popoverTip(tip, arrowEdge: .bottom)
        } else {
            content
        }
    }
}

// MARK: - OVL-14

struct SystemOverlays: View {
    @State private var permission = "not asked in this run"
    @State private var photo: PhotosPickerItem?
    @State private var importerShown = false
    @State private var imported = "none"
    @State private var note = ""

    var body: some View {
        Element(
            id: "OVL-14",
            title: "System overlays",
            note: "Each of these is drawn by the system, some of them by another process. The app only learns the answer."
        ) {
            Caption("The permission alert. iOS shows it once; after that the answer comes back with no alert")
            Button("Ask to send notifications", systemImage: "bell") {
                Task {
                    let granted = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
                    permission = granted == true ? "allowed" : "not allowed"
                }
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("OVL-14-permission")
            Readout("notifications: \(permission)")

            Caption("The share sheet")
            ShareLink(item: OverlayLinks.product, subject: Text("A coat from the demo shop")) {
                Label("Share a product link", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("OVL-14-share")

            Caption("PhotosPicker. It needs no permission: the app gets only the photo that is picked, and this row does not load it")
            PhotosPicker(selection: $photo, matching: .images) {
                Label("Pick a photo", systemImage: "photo")
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("OVL-14-photos")
            Readout("photo picked: \(photo == nil ? "no" : "yes")")

            Caption("fileImporter")
            Button("Pick a file", systemImage: "folder") {
                importerShown = true
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("OVL-14-files")
            Readout("files picked: \(imported)")

            Caption("The keyboard")
            TextField("Tap to open the keyboard", text: $note)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("OVL-14-keyboard")
        }
        .fileImporter(isPresented: $importerShown, allowedContentTypes: [.pdf, .plainText, .image]) { result in
            // Only the fact that a file was picked is shown: its name is the user's own.
            switch result {
            case .success: imported = "1"
            case .failure: imported = "none, the picker reported an error"
            }
        }
    }
}

private enum OverlayLinks {
    static let product = URL(string: "https://example.com/products/7")!
}

// MARK: - OVL-52

/// The row only opens the inspector. The inspector itself belongs to the whole screen, so the
/// section screen holds its state and attaches it: inside a scroll view it would wrap the row
/// in a column of its own.
struct Inspectors: View {
    @Binding var shown: Bool
    let quantity: Int
    let gift: Bool

    var body: some View {
        Element(
            id: "OVL-52",
            title: "inspector",
            note: "On a wide window the inspector is a column at the trailing edge. On an iPhone it is a sheet."
        ) {
            Button("Show the inspector", systemImage: "sidebar.trailing") {
                shown.toggle()
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("OVL-52-open")
            Readout("quantity: \(quantity) · gift wrap: \(gift ? "yes" : "no")")
        }
    }
}

struct InspectorContent: View {
    @Binding var shown: Bool
    @Binding var quantity: Int
    @Binding var gift: Bool

    var body: some View {
        Form {
            Section("Order line") {
                Stepper("Quantity: \(quantity)", value: $quantity, in: 1...9)
                Toggle("Gift wrap", isOn: $gift)
            }
            Button("Close") {
                shown = false
            }
            .accessibilityIdentifier("OVL-52-close")
        }
        .inspectorColumnWidth(min: 240, ideal: 300, max: 360)
        .presentationDetents([.medium, .large])
        .accessibilityIdentifier("OVL-52-inspector")
        .presentedInCatalog()
    }
}
