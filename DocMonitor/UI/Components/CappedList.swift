import SwiftUI

// How many rows a panel list shows before it scrolls or collapses
nonisolated enum RowCap {
    static let rows = 5

    // Height showing five and a half rows, so it is visible that there is more; nil shows everything
    static func height(contentHeight: CGFloat, rowCount: Int) -> CGFloat? {
        guard rowCount > rows, contentHeight > 0 else { return nil }
        return contentHeight * (CGFloat(rows) + 0.5) / CGFloat(rowCount)
    }
}

// A card with uniform rows. Always a ScrollView, so rows keep their state when the cap changes
struct CappedList<Content: View>: View {
    let rowCount: Int
    let isCapped: Bool
    @ViewBuilder let content: () -> Content

    @State private var contentHeight: CGFloat = 0

    var body: some View {
        let height = isCapped ? RowCap.height(contentHeight: contentHeight, rowCount: rowCount) : nil

        ScrollView {
            content()
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollIndicators(.never)    // the half-cut row already shows there is more
        .scrollDisabled(height == nil)
        .frame(height: height)
        .fixedSize(horizontal: false, vertical: height == nil)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .cardSurface()
    }
}
