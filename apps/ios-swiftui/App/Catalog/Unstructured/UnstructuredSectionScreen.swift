import SwiftUI
import UIKit

/// Catalog section PLC: content with no structure. Rows PLC-01 to PLC-10 and PLC-51 to PLC-53.
///
/// Every row holds something SwiftUI does not draw itself: a UIKit view, a web page, a map,
/// a video, a game. SwiftUI knows where the view is and how large, and nothing of what is in it.
struct UnstructuredSectionScreen: View {
    var body: some View {
        SectionPage(title: "Content with no structure", code: "PLC") {
            KitViews()
            KitViewController()
            WebViewRow()
            MapsRow()
            VideoRow()
            CameraRow()
            LottieRow()
            ChartsRow()
            SwiftUIInsideUIKit()
            WebsiteRow()
            OtherProcessRow()
            GameAnd3DRow()
            DrawingAndDocumentsRow()
        }
    }
}

extension View {
    /// The frame of a piece of content SwiftUI does not draw: a fixed height, cut to rounded
    /// corners, with a thin line around it.
    func contentFrame(height: CGFloat) -> some View {
        frame(maxWidth: .infinity)
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .strokeBorder(Theme.outlineVariant, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

/// What a row shows in place of content it cannot show here.
struct ContentNotice: View {
    let title: String
    let text: String
    var symbol = "exclamationmark.triangle"

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol)
                .appFont(.titleSmall)
                .foregroundStyle(Theme.onSurface)
            Text(text)
                .appFont(.bodySmall)
                .foregroundStyle(Theme.onSurfaceVariant)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
    }
}

// MARK: - PLC-01

private struct KitViews: View {
    @State private var level = 0.6

    var body: some View {
        Element(
            id: "PLC-01",
            title: "UIViewRepresentable",
            note: "A UIKit view inside SwiftUI. SwiftUI gives it a place and a size, and passes values in. What the view draws is its own business."
        ) {
            Caption("A UILabel")
            KitLabel(text: "This line is a UILabel. It wraps like text, and UIKit draws it.")
                .accessibilityIdentifier("PLC-01-label")

            Caption("A UIView that draws itself in draw(_:). The slider is SwiftUI")
            KitMeter(level: level)
                .contentFrame(height: 88)
                .accessibilityIdentifier("PLC-01-meter")
            Slider(value: $level)
                .accessibilityIdentifier("PLC-01-level")
            Readout("level: \(Int((level * 100).rounded())) percent")
        }
    }
}

private struct KitLabel: UIViewRepresentable {
    let text: String

    func makeUIView(context: Context) -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        return label
    }

    func updateUIView(_ label: UILabel, context: Context) {
        label.text = text
    }

    /// A label has no height of its own until it knows its width.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UILabel, context: Context) -> CGSize? {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 10_000
        let fitted = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: min(fitted.width, width), height: fitted.height)
    }
}

private struct KitMeter: UIViewRepresentable {
    let level: Double

    func makeUIView(context: Context) -> MeterView {
        MeterView()
    }

    func updateUIView(_ view: MeterView, context: Context) {
        view.level = level
        view.mirrored = context.environment.layoutDirection == .rightToLeft
    }
}

/// Twelve bars, drawn with Core Graphics. The bars up to the level are filled.
private final class MeterView: UIView {
    var level = 0.0 {
        didSet { setNeedsDisplay() }
    }

    /// Set from SwiftUI's layout direction: the bars then fill from the right, like the slider.
    var mirrored = false {
        didSet { setNeedsDisplay() }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .secondarySystemBackground
        contentMode = .redraw
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("MeterView is made in code")
    }

    override func tintColorDidChange() {
        super.tintColorDidChange()
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        let bars = 12
        let inset = bounds.insetBy(dx: 12, dy: 12)
        let gap: CGFloat = 6
        let width = (inset.width - gap * CGFloat(bars - 1)) / CGFloat(bars)
        for index in 0..<bars {
            let height = inset.height * (0.3 + 0.7 * CGFloat(index + 1) / CGFloat(bars))
            let offset = CGFloat(index) * (width + gap)
            let bar = CGRect(
                x: mirrored ? inset.maxX - offset - width : inset.minX + offset,
                y: inset.maxY - height,
                width: width,
                height: height
            )
            let filled = Double(index) + 0.5 < level * Double(bars)
            (filled ? tintColor : UIColor.tertiaryLabel).setFill()
            UIBezierPath(roundedRect: bar, cornerRadius: 3).fill()
        }
    }
}

// MARK: - PLC-02

private struct KitViewController: View {
    var body: some View {
        Element(
            id: "PLC-02",
            title: "UIViewControllerRepresentable",
            note: "A whole UIKit view controller: a label, a button, and its own state. SwiftUI does not know the count."
        ) {
            KitCounter()
                .contentFrame(height: 132)
                .accessibilityIdentifier("PLC-02-controller")
        }
    }
}

private struct KitCounter: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> CounterViewController {
        CounterViewController()
    }

    func updateUIViewController(_ controller: CounterViewController, context: Context) {}
}

private final class CounterViewController: UIViewController {
    private let label = UILabel()
    private var count = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .secondarySystemBackground

        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        label.accessibilityIdentifier = "PLC-02-count"
        show()

        var configuration = UIButton.Configuration.filled()
        configuration.title = "A UIButton"
        let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
            self?.count += 1
            self?.show()
        })
        button.accessibilityIdentifier = "PLC-02-button"

        let stack = UIStackView(arrangedSubviews: [label, button])
        stack.axis = .vertical
        stack.spacing = 12
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -12),
        ])
    }

    private func show() {
        label.text = count == 1 ? "Pressed 1 time" : "Pressed \(count) times"
    }
}

// MARK: - PLC-09

private struct SwiftUIInsideUIKit: View {
    var body: some View {
        Element(
            id: "PLC-09",
            title: "SwiftUI inside UIKit",
            note: "The other way round: SwiftUI views that live in a UIKit screen. They are not part of the SwiftUI screen around "
                + "them, so they start again from the system's tint, text size and layout direction."
        ) {
            Caption("UIHostingController: a SwiftUI card as a child of a UIKit view controller")
            KitScreen()
                .contentFrame(height: 196)
                .accessibilityIdentifier("PLC-09-hosting")

            Caption("UIHostingConfiguration: SwiftUI as the content of UITableView cells")
            KitTable()
                .contentFrame(height: 192)
                .accessibilityIdentifier("PLC-09-table")
        }
    }
}

private struct KitScreen: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> HostingScreenController {
        HostingScreenController()
    }

    func updateUIViewController(_ controller: HostingScreenController, context: Context) {}
}

/// A UIKit screen: a UILabel on top, and a SwiftUI view under it in a UIHostingController.
private final class HostingScreenController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .secondarySystemBackground

        let label = UILabel()
        label.text = "UIKit: a UILabel in a UIViewController"
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)

        let hosting = UIHostingController(rootView: HostedCard())
        hosting.view.backgroundColor = .clear
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(hosting)
        view.addSubview(hosting.view)
        hosting.didMove(toParent: self)

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: view.topAnchor, constant: 12),
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            hosting.view.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 8),
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -12),
        ])
    }
}

private struct HostedCard: View {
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

private struct KitTable: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ProductTableController {
        ProductTableController(style: .plain)
    }

    func updateUIViewController(_ controller: ProductTableController, context: Context) {}
}

/// A UITableView whose cells take SwiftUI views as their content.
private final class ProductTableController: UITableViewController {
    private let products = Array(ShopData.products.prefix(3))

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "product")
        tableView.isScrollEnabled = false
        tableView.rowHeight = 64
        tableView.backgroundColor = .secondarySystemBackground
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        products.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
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

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
    }
}
