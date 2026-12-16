import SwiftUI

enum HRZone: Int, CaseIterable, Identifiable {
    case z1 = 1, z2, z3, z4, z5
    var id: Int { rawValue }

    /// Lower bound as a fraction of max heart rate.
    var lowerFraction: Double { [0.5, 0.6, 0.7, 0.8, 0.9][rawValue - 1] }

    /// Saturated zone colours close to Apple's workout heart-rate zones.
    var color: Color {
        switch self {
        case .z1: Color(red: 0.04, green: 0.52, blue: 1.00)
        case .z2: Color(red: 0.00, green: 0.82, blue: 0.86)
        case .z3: Color(red: 0.55, green: 0.90, blue: 0.10)
        case .z4: Color(red: 1.00, green: 0.58, blue: 0.00)
        case .z5: Color(red: 1.00, green: 0.18, blue: 0.33)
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
