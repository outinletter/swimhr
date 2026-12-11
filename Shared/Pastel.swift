import SwiftUI
#if canImport(UIKit) && !os(watchOS)
import UIKit
#endif

/// Palette: pastel on dark backgrounds (watch, dark mode); deeper shades in light mode so text meets 4.5:1 contrast.
private func adaptive(_ light: (Double, Double, Double), _ dark: (Double, Double, Double)) -> Color {
    #if canImport(UIKit) && !os(watchOS)
    return Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: dark.0, green: dark.1, blue: dark.2, alpha: 1)
        : UIColor(red: light.0, green: light.1, blue: light.2, alpha: 1) })
    #else
    return Color(red: dark.0, green: dark.1, blue: dark.2)
    #endif
}

extension ShapeStyle where Self == Color {
    static var pRed: Color { adaptive((0.86, 0.20, 0.28), (1.00, 0.55, 0.58)) }
    static var pOrange: Color { adaptive((0.74, 0.32, 0.00), (1.00, 0.72, 0.50)) }
    static var pYellow: Color { adaptive((0.60, 0.40, 0.00), (1.00, 0.86, 0.52)) }
    static var pGreen: Color { adaptive((0.10, 0.52, 0.25), (0.55, 0.86, 0.66)) }
    static var pMint: Color { adaptive((0.00, 0.50, 0.45), (0.55, 0.88, 0.82)) }
    static var pTeal: Color { adaptive((0.00, 0.50, 0.58), (0.52, 0.82, 0.86)) }
    static var pCyan: Color { adaptive((0.00, 0.47, 0.72), (0.50, 0.80, 0.95)) }
    static var pBlue: Color { adaptive((0.20, 0.38, 0.88), (0.55, 0.68, 0.98)) }
    static var pIndigo: Color { adaptive((0.36, 0.34, 0.84), (0.66, 0.64, 0.95)) }
    static var pPurple: Color { adaptive((0.58, 0.30, 0.80), (0.78, 0.64, 0.95)) }
    static var pPink: Color { adaptive((0.80, 0.20, 0.50), (0.98, 0.64, 0.80)) }
}

extension ShapeStyle where Self == Color {
    /// Secondary text with enough contrast (system .secondary is about 3.4:1 on white).
    static var textSub: Color { Color.primary.opacity(0.72) }
}
