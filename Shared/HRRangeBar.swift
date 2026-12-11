import SwiftUI

/// Horizontal bar from session minimum to maximum heart rate, with a dot at the current value.
struct HRRangeBar: View {
    var minHR: Double?
    var maxHR: Double?
    var current: Double?
    var barHeight: CGFloat = 10
    var dotSize: CGFloat = 16
    var showsLabels = true
    /// When set, the bar is painted by the heart-rate zones that fall inside the min–max range.
    var zoneMaxHR: Double?

    /// Hard-edged colour stops at the zone boundaries, placed where the dot's centre would be.
    private func stops(width: CGFloat) -> [Gradient.Stop] {
        guard let zoneMaxHR, let lo = minHR, let hi = maxHR, width > 0 else {
            let colors = HRZone.allCases.map(\.fillColor)
            return colors.enumerated().map { .init(color: $1, location: Double($0) / Double(colors.count - 1)) }
        }
        var color = (HRZone.zone(for: lo, maxHR: zoneMaxHR) ?? .z1).fillColor
        var result: [Gradient.Stop] = [.init(color: color, location: 0)]
        for zone in HRZone.allCases.dropFirst() {
            let bound = zone.lowerFraction * zoneMaxHR
            guard bound > lo, bound <= hi, hi > lo else { continue }
            let x = (CGFloat((bound - lo) / (hi - lo)) * (width - dotSize) + dotSize / 2) / width
            result.append(.init(color: color, location: x))
            color = zone.fillColor
            result.append(.init(color: color, location: x))
        }
        result.append(.init(color: color, location: 1))
        return result
    }

    /// 0...1 position of the current value inside the min–max range.
    static func position(min: Double?, max: Double?, current: Double?) -> Double? {
        guard let min, let max, let current else { return nil }
        guard max > min else { return 0.5 }
        return Swift.min(Swift.max((current - min) / (max - min), 0), 1)
    }

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(LinearGradient(stops: stops(width: w),
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(height: barHeight)
                    if let p = Self.position(min: minHR, max: maxHR, current: current) {
                        Circle()
                            .fill(.white)
                            .overlay(Circle().stroke(.black, lineWidth: 2))
                            .frame(width: dotSize, height: dotSize)
                            .offset(x: CGFloat(p) * (w - dotSize))
                            .animation(.easeOut(duration: 0.4), value: p)
                    }
                }
                .frame(height: geo.size.height)
            }
            .frame(height: dotSize)
            if showsLabels {
            HStack {
                Text(minHR.map { "\(Int($0))" } ?? "--")
                Spacer()
                Text(maxHR.map { "\(Int($0))" } ?? "--")
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.textSub)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Heart rate \(current.map { "\(Int($0))" } ?? "unknown"), range \(minHR.map { "\(Int($0))" } ?? "-") to \(maxHR.map { "\(Int($0))" } ?? "-")")
    }
}
