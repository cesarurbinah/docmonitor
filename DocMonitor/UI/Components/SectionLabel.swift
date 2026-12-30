import SwiftUI

struct SectionLabel: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(AppFont.label)
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 4)
    }
}

struct CountBadge: View {
    let count: Int

    var body: some View {
        Text("\(count)")
            .font(AppFont.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(.white.opacity(0.12))
                    .strokeBorder(.white.opacity(0.18), lineWidth: 0.5)
            )
    }
}
