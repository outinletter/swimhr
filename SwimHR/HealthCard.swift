import SwiftUI

/// Rounded white card with a colored category header, in the style of the Health app.
struct HealthCard<Content: View>: View {
    let title: String
    let systemImage: String
    var tint: Color = .pCyan
    var trailing: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(title, systemImage: systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer()
                if let trailing {
                    Text(trailing).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Big number with small unit, Health-style.
struct BigValue: View {
    let value: String
    var unit: String = ""
    var font: Font = .system(.title, design: .rounded).weight(.semibold)

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(value).font(font).monospacedDigit()
            if !unit.isEmpty {
                Text(unit).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            }
        }
    }
}

/// Small labelled metric for two-column grids.
struct MetricTile: View {
    let label: String
    let value: String
    var unit: String = ""
    var tint: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.footnote).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.system(.title2, design: .rounded).weight(.semibold)).monospacedDigit()
                    .foregroundStyle(tint)
                if !unit.isEmpty {
                    Text(unit).font(.footnote.weight(.semibold)).foregroundStyle(tint.opacity(0.8))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title).font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
    }
}
