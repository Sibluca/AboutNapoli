import SwiftUI

/// The bold title of a section ("Dove si trova", "In programma"…), marked as a heading for VoiceOver,
/// with an optional grey count or progress on the right ("12", "3 su 10").
struct DetailSectionTitle: View {
    let text: String
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text)
                .font(.title3.bold())
                .foregroundStyle(.primary)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Spacer()
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// The grey "›" at the end of a row that opens a page.
struct DisclosureChevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }
}

/// The "×" in the top-left corner of a sheet or full-screen page.
struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
        }
        .tint(.primary)
        .accessibilityLabel(String(localized: "Chiudi"))
    }
}

/// "Mostra tutti i 12" / "Mostra meno" under a list that shows only its first rows.
struct ShowMoreButton: View {
    let isExpanded: Bool
    /// The title while the list is shortened.
    let title: String
    var minHeight: CGFloat = 48
    let action: () -> Void

    var body: some View {
        Button {
            withAnimation(.snappy(duration: 0.3), action)
        } label: {
            Text(isExpanded ? String(localized: "Mostra meno") : title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(maxWidth: .infinity, minHeight: minHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The "•••" label of a row's options menu, with a full 44-point tap area.
struct MoreMenuLabel: View {
    var body: some View {
        Image(systemName: "ellipsis")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Theme.secondaryText)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }
}
