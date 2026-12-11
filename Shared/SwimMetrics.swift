import SwiftUI

enum HRZone: Int, CaseIterable, Identifiable {
    case z1 = 1, z2, z3, z4, z5
    var id: Int { rawValue }

    /// Lower bound as a fraction of max heart rate.
    var lowerFraction: Double { [0.5, 0.6, 0.7, 0.8, 0.9][rawValue - 1] }

    var color: Color {
        switch self {
        case .z1: .gray
        case .z2: .pBlue
        case .z3: .pGreen
        case .z4: .pOrange
        case .z5: .pRed
        }
    }

    /// Bright shade for bars and dots; `color` is darkened in light mode for text.
    var fillColor: Color {
        switch self {
        case .z1: .gray
        case .z2: Color(red: 0.55, green: 0.68, blue: 0.98)
        case .z3: Color(red: 0.55, green: 0.86, blue: 0.66)
        case .z4: Color(red: 1.00, green: 0.72, blue: 0.50)
        case .z5: Color(red: 1.00, green: 0.55, blue: 0.58)
        }
    }

    static func zone(for hr: Double, maxHR: Double) -> HRZone? {
        let f = hr / maxHR
        return allCases.last { f >= $0.lowerFraction }
    }
}

enum SwimFormat {
    static func duration(_ t: TimeInterval) -> String {
        let s = Int(t.rounded())
        return s >= 3600
            ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
            : String(format: "%d:%02d", s / 60, s % 60)
    }

    /// Pace per 100 m.
    static func pace(seconds: TimeInterval, meters: Double) -> String {
        guard meters > 0 else { return "--" }
        return duration(seconds / meters * 100)
    }

    /// Heart-rate samples outside this band are treated as sensor noise.
    static let plausibleHR: ClosedRange<Double> = 35...225
}
