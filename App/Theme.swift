import HistaclockCore
import SwiftUI

extension Color {
    init(_ hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
    static let ink = Color(0x14201C)
    static let muted = Color(0x4A5A55)
    static let brand = Color(0x0F5F58)
    static let page = Color(0xF4F6F5)
    static let line = Color(0xD5DDDA)
}

extension Band {
    var colors: (background: Color, text: Color) {
        switch self {
        case .fresh: (Color(0xDCFCE7), Color(0x14532D))
        case .soon: (Color(0xFEF3C7), Color(0x78350F))
        case .toss: (Color(0xFEE2E2), Color(0x7F1D1D))
        case .frozen: (Color(0xE0F2FE), Color(0x0C4A6E))
        }
    }
}

struct Badge: View {
    let text: String
    let background: Color
    let foreground: Color
    var body: some View {
        Text(text).font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(background, in: Capsule())
            .foregroundStyle(foreground)
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(maxWidth: .infinity, minHeight: 50)
            .background(Color.brand.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 14))
            .foregroundStyle(.white)
    }
}

struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.subheadline.weight(.medium)).frame(maxWidth: .infinity, minHeight: 44)
            .background(Color.white.opacity(configuration.isPressed ? 0.6 : 1), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.line))
            .foregroundStyle(Color.ink)
    }
}

struct Chip: View {
    let label: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(label).font(.subheadline.weight(.medium))
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(selected ? Color.brand : .white, in: Capsule())
                .overlay(Capsule().stroke(selected ? Color.brand : .line))
                .foregroundStyle(selected ? .white : Color.ink)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

extension View {
    func card() -> some View {
        frame(maxWidth: .infinity, alignment: .leading).padding(16)
            .background(.white, in: RoundedRectangle(cornerRadius: 16))
    }

    /// The shared scrolling page layout.
    func page(_ title: String) -> some View {
        ScrollView { VStack(alignment: .leading, spacing: 12) { self }.padding(20) }
            .background(Color.page)
            .foregroundStyle(Color.ink)
            .navigationTitle(title)
    }
}
