import SwiftUI

/// Pastel palette used instead of the system primary colors.
extension ShapeStyle where Self == Color {
    static var pRed: Color { Color(red: 1.00, green: 0.55, blue: 0.58) }
    static var pOrange: Color { Color(red: 1.00, green: 0.72, blue: 0.50) }
    static var pYellow: Color { Color(red: 1.00, green: 0.86, blue: 0.52) }
    static var pGreen: Color { Color(red: 0.55, green: 0.86, blue: 0.66) }
    static var pMint: Color { Color(red: 0.55, green: 0.88, blue: 0.82) }
    static var pTeal: Color { Color(red: 0.52, green: 0.82, blue: 0.86) }
    static var pCyan: Color { Color(red: 0.50, green: 0.80, blue: 0.95) }
    static var pBlue: Color { Color(red: 0.55, green: 0.68, blue: 0.98) }
    static var pIndigo: Color { Color(red: 0.66, green: 0.64, blue: 0.95) }
    static var pPurple: Color { Color(red: 0.78, green: 0.64, blue: 0.95) }
    static var pPink: Color { Color(red: 0.98, green: 0.64, blue: 0.80) }
}
