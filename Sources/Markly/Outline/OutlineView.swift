import SwiftUI

struct OutlineView: View {
    let headings: [Heading]
    let active: String?
    let onSelect: (String) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    Spacer(minLength: 18)

                    ForEach(headings) { h in
                        OutlineRow(
                            heading: h,
                            isActive: active == h.id,
                            onSelect: onSelect
                        )
                        .id(h.id)
                    }

                    if headings.isEmpty {
                        VStack(spacing: 6) {
                            Image(systemName: "text.alignleft")
                                .font(.system(size: 18))
                                .foregroundColor(.secondary.opacity(0.4))
                            Text("No headings")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    }

                    Spacer(minLength: 24)
                }
            }
            .scrollIndicators(.never)
            .onChange(of: active) { newId in
                guard let id = newId else { return }
                withAnimation(.easeOut(duration: 0.22)) {
                    proxy.scrollTo(id, anchor: .center)
                }
            }
        }
        .overlay(
            Rectangle()
                .frame(width: 0.5)
                .foregroundColor(Color.primary.opacity(0.06)),
            alignment: .trailing
        )
    }
}

private struct OutlineRow: View {
    let heading: Heading
    let isActive: Bool
    let onSelect: (String) -> Void
    @State private var hovering = false

    var body: some View {
        Button {
            onSelect(heading.id)
        } label: {
            HStack(spacing: 0) {
                Rectangle()
                    .fill(isActive ? Color.accentColor : Color.clear)
                    .frame(width: 2)
                    .padding(.vertical, 1)

                HStack(spacing: 4) {
                    ForEach(0..<max(0, heading.level - 1), id: \.self) { _ in
                        Color.clear.frame(width: 8, height: 1)
                    }
                    Text(heading.text)
                        .font(.system(size: fontSize, weight: weight))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .foregroundColor(textColor)
                }
                .padding(.leading, 10)
                Spacer(minLength: 0)
            }
            .padding(.trailing, 14)
            .padding(.vertical, 3.5)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(rowBackground)
                    .padding(.leading, 4)
                    .padding(.trailing, 8)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }

    private var fontSize: CGFloat {
        switch heading.level {
        case 1: return 12.5
        case 2: return 12
        default: return 11.5
        }
    }

    private var weight: Font.Weight {
        if isActive { return .semibold }
        return heading.level <= 2 ? .medium : .regular
    }

    private var textColor: Color {
        if isActive { return .primary }
        if heading.level <= 2 { return .primary.opacity(0.82) }
        return .secondary
    }

    private var rowBackground: Color {
        if isActive { return Color.accentColor.opacity(0.10) }
        if hovering { return Color.primary.opacity(0.05) }
        return .clear
    }
}
