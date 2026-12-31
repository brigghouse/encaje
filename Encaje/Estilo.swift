import SwiftUI
import UIKit

extension Color {
    init(_ h: UInt32) { self.init(red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255) }
    private static func par(_ claro: UInt32, _ oscuro: UInt32) -> Color {
        Color(UIColor { UIColor(Color($0.userInterfaceStyle == .dark ? oscuro : claro)) })
    }
    /// Mesa de papel: crudo de día, casi negro cálido de noche.
    static let mesa = par(0xF3ECDF, 0x1A1815)
    static let hueco = par(0xDDD2BE, 0x34302A)
    static let tinta = par(0x231F1A, 0xF3ECDF)
    static let sobreTinta = par(0xF3ECDF, 0x1A1815)
    static let suave = par(0x655C4F, 0xB5AB9B)

    /// Colores de barro esmaltado.
    static let barros: [Color] = [0xC8553D, 0xE0A030, 0x2C7D86, 0x8A4F7A, 0x6F8F3C, 0x6FA5CC, 0xA3363B, 0x4C5FA8, 0xD98BA0, 0x7A6A55].map { Color($0) }
}

extension Font {
    /// Los títulos van con New York, la letra con remates del iPhone.
    static func titulo(_ e: Font.TextStyle) -> Font { .system(e, design: .serif, weight: .semibold) }
}

struct BotonLleno: ButtonStyle {
    var principal = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, 16)
            .background(principal ? Color.tinta : Color.hueco, in: .capsule)
            .foregroundStyle(principal ? Color.sobreTinta : Color.tinta)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
