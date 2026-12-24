import Shared
import SwiftUI

/// Catalog row NAV-K03: the shop's bag drawn in SwiftUI. The rows, the prices and the sums come
/// from the shared Kotlin code; nothing here is Compose. This is the other kind of Kotlin
/// Multiplatform app: shared logic with a native UI.
struct BagScreen: View {
    let onClose: () -> Void
    private let bag = NativeBag()
    @State private var lines: [NativeBagLine] = []
    @State private var promo = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(lines, id: \.id) { line in
                        HStack(spacing: 12) {
                            AsyncImage(url: URL(string: line.photoUrl)) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Color.secondary.opacity(0.2)
                            }
                            .frame(width: 56, height: 72)
                            .clipShape(RoundedRectangle(cornerRadius: 6))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(line.name).font(.headline)
                                Text(line.detail).font(.subheadline).foregroundStyle(.secondary)
                                Stepper("Qty \(line.quantity)", value: quantity(of: line), in: 1...9)
                                    .accessibilityIdentifier("NAV-K03-quantity-\(line.id)")
                            }
                            Spacer()
                            Text(line.price).monospacedDigit()
                        }
                    }
                    .onDelete { offsets in
                        for index in offsets { bag.remove(lineId: lines[index].id) }
                        reload()
                    }
                } footer: {
                    Text("The same two things the Compose bag starts with. This bag is its own: changes here do not reach the Compose shop.")
                }

                Section("Promo code") {
                    // Typed text is masked by default in a recording.
                    TextField("Code", text: $promo)
                        .textInputAutocapitalization(.characters)
                        .accessibilityIdentifier("NAV-K03-promo")
                }

                Section {
                    LabeledContent("Subtotal", value: bag.subtotal())
                    LabeledContent("Delivery", value: bag.delivery())
                    LabeledContent("Total", value: bag.total()).bold()
                }
            }
            .navigationTitle("Bag in SwiftUI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark", action: onClose)
                        .accessibilityIdentifier("NAV-K03-close")
                }
            }
            .onAppear(perform: reload)
        }
    }

    private func reload() {
        lines = bag.lines()
    }

    private func quantity(of line: NativeBagLine) -> Binding<Int> {
        Binding(
            get: { Int(line.quantity) },
            set: { value in
                bag.setQuantity(lineId: line.id, quantity: Int32(value))
                reload()
            }
        )
    }
}
