import SwiftUI
import UIKit

/// Row PLC-09: SwiftUI inside UIKit. This file is the one place on the UIKit side where SwiftUI
/// views are written.
///
/// The SwiftUI views live in a UIKit screen. They are not part of a SwiftUI screen, so they take
/// the system's tint, text size and layout direction from the UIKit views around them.
enum UKPLCHosting {
    static func row(in controller: UIViewController) -> UKElementRow {
        let row = UKElementRow(
            id: "PLC-09",
            title: "SwiftUI inside UIKit",
            note: "SwiftUI views in a UIKit screen. UIKit gives each a place and a size; SwiftUI draws what is inside, "
                + "with views of its own that are not UIKit views."
        )
        row.caption("UIHostingController: a SwiftUI card as a child of the page's view controller")
        let hosting = UIHostingController(rootView: UKPLCHostedCard())
        hosting.view.backgroundColor = .clear
        controller.addChild(hosting)
        let holder = UIView()
        holder.backgroundColor = .secondarySystemBackground
        let label = UILabel()
        label.text = "UIKit: a UILabel above the hosted view"
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.setContentHuggingPriority(.required, for: .vertical)
        let column = UIStackView([label, hosting.view], spacing: 8)
        holder.addSubview(column)
        column.pin(to: holder, insets: NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
        hosting.didMove(toParent: controller)
        let frame = UKPLCFrame(holder, height: 196)
        frame.accessibilityIdentifier = "PLC-09-hosting"
        row.add(frame, fullWidth: true)

        // The SDK's block marker on the UIKit view around the SwiftUI card blocks the card too.
        let block = UISwitch()
        block.accessibilityIdentifier = "PLC-09-block"
        block.addAction(UIAction { [weak frame, weak block] _ in
            frame?.recordingMarker(block?.isOn == true ? .block : .none)
        }, for: .valueChanged)
        let blockLabel = UKLabel("Block the card above, a UIKit view, in the recording", style: .bodyMedium)
        row.add(UIStackView([blockLabel, block], axis: .horizontal, spacing: 12, alignment: .center), fullWidth: true)

        row.caption("UIHostingConfiguration: SwiftUI as the content of UITableView cells")
        let table = UKPLCHostedTable()
        let embedded = UKEmbedded(table, minimumHeight: 192)
        embedded.accessibilityIdentifier = "PLC-09-table"
        table.accessibilityIdentifier = "PLC-09-table-view"
        row.add(embedded, fullWidth: true)
        return row
    }
}

/// The card in the hosting controller: a toggle and a stepper with state of their own.
private struct UKPLCHostedCard: View {
    @State private var gift = false
    @State private var count = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SwiftUI: a card in a UIHostingController")
                .font(.subheadline.weight(.semibold))
            Toggle("Gift wrap", isOn: $gift)
                .accessibilityIdentifier("PLC-09-gift")
            Stepper("Items: \(count)", value: $count, in: 1...9)
                .accessibilityIdentifier("PLC-09-items")
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// A UITableView whose cells take SwiftUI views as their content.
final class UKPLCHostedTable: UITableView, UITableViewDataSource, UITableViewDelegate {
    private let products = Array(ShopData.products.prefix(3))

    init() {
        super.init(frame: .zero, style: .plain)
        dataSource = self
        delegate = self
        register(UITableViewCell.self, forCellReuseIdentifier: "product")
        rowHeight = 64
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        products.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "product", for: indexPath)
        let product = products[indexPath.row]
        cell.backgroundColor = .clear
        cell.contentConfiguration = UIHostingConfiguration {
            HStack(spacing: 12) {
                Image(systemName: "tshirt")
                    .font(.title3)
                    .foregroundStyle(.tint)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(product.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text(product.brand)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(formatPrice(product.price))
                    .font(.subheadline.monospacedDigit())
            }
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
