import HistaclockCore
import SwiftUI
import UIKit

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

extension Color {
    init(_ hex: UInt32) { self.init(uiColor: UIColor(hex: hex)) }

    /// A colour that follows light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { UIColor(hex: $0.userInterfaceStyle == .dark ? dark : light) })
    }

    // Histaclock identity: warm paper, deep teal, and one freshness ring.
    static let page = Color(light: 0xF7F5F0, dark: 0x0F1413)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1B2221)
    static let ink = Color(light: 0x17211F, dark: 0xEEF3F1)
    static let muted = Color(light: 0x4C5A57, dark: 0xA9B8B4)
    static let brand = Color(light: 0x0E5C54, dark: 0x5FD0BD)
    static let tint = Color(light: 0xE3EFEC, dark: 0x233430)
    static let outline = Color(light: 0xD8DDD9, dark: 0x35423F)
    /// Text on a brand-filled control.
    static let inverse = Color(light: 0xFFFFFF, dark: 0x07211D)
    static let warning = Color(light: 0xA1211B, dark: 0xFF9C94)
}

enum Space {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let page: CGFloat = 20
}

enum Radius {
    static let control: CGFloat = 26
    static let card: CGFloat = 26
}

extension Band {
    var badge: (symbol: String, background: Color, text: Color) {
        switch self {
        case .fresh: ("checkmark.circle.fill", Color(light: 0xDCFCE7, dark: 0x153D26), Color(light: 0x14532D, dark: 0xBBF7D0))
        case .soon: ("clock.fill", Color(light: 0xFEF3C7, dark: 0x47300B), Color(light: 0x78350F, dark: 0xFDE68A))
        case .toss: ("exclamationmark.triangle.fill", Color(light: 0xFEE2E2, dark: 0x4C1D1D), Color(light: 0x7F1D1D, dark: 0xFECACA))
        case .frozen: ("snowflake", Color(light: 0xE0F2FE, dark: 0x0F3550), Color(light: 0x0C4A6E, dark: 0xBAE6FD))
        }
    }
}

/// State is carried by the symbol and the words, not only the colour.
struct Badge: View {
    let text: String
    let symbol: String
    let background: Color
    let foreground: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).accessibilityHidden(true)
            Text(text)
        }
        .font(.caption.weight(.bold))
        .padding(.horizontal, 10).padding(.vertical, 4)
        .background(background, in: Capsule())
        .foregroundStyle(foreground)
    }
}

extension Badge {
    /// Past a safety limit, freezing is not an option, so the badge must not offer it.
    init(reading: ClockReading) {
        let badge = reading.band.badge
        self.init(text: reading.pastSafetyLimit ? String(localized: "Toss it") : reading.band.label,
                  symbol: badge.symbol, background: badge.background, foreground: badge.text)
    }
}

private struct Surface: ViewModifier {
    let fill: Color
    let radius: CGFloat
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(fill, in: shape)
            // An edge appears only when the person asks for more contrast.
            .overlay(shape.strokeBorder(Color.ink.opacity(contrast == .increased ? 0.6 : 0), lineWidth: 1))
    }
}

extension View {
    func surface(fill: Color = .surface, radius: CGFloat = Radius.card) -> some View {
        modifier(Surface(fill: fill, radius: radius))
    }

    func card() -> some View {
        frame(maxWidth: .infinity, alignment: .leading).padding(20).surface()
    }

    /// The shared scrolling page layout. `heading` replaces the title shown at the top of the page.
    func page(_ title: String, heading: String? = nil) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.medium) {
                Text(heading ?? title)
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                self
            }
            .padding(Space.page)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(AliveBackground())
        .foregroundStyle(Color.ink)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        // The big heading above is the title; this keeps the small one out of the bar.
        .toolbar { ToolbarItem(placement: .principal) { Color.clear.accessibilityHidden(true) } }
    }

    func sectionHeading() -> some View {
        font(.subheadline.weight(.bold)).foregroundStyle(Color.muted).accessibilityAddTraits(.isHeader)
    }
}

private struct PressableBody: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    let configuration: ButtonStyleConfiguration
    let primary: Bool

    var body: some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .padding(.horizontal, Space.small).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: primary ? 52 : 44)
            .foregroundStyle(primary ? Color.inverse : Color.brand)
            .surface(fill: primary ? .brand : .tint, radius: Radius.control)
            .scaleEffect(pressed && !reduceMotion ? 0.98 : 1)
            .opacity(isEnabled ? (pressed ? 0.85 : 1) : 0.45)
            .animation(reduceMotion ? nil : .spring(duration: 0.2), value: pressed)
            .contentShape(Rectangle())
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressableBody(configuration: configuration, primary: true)
    }
}

struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressableBody(configuration: configuration, primary: false)
    }
}

struct Chip: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                Text(label)
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: 44)
            .background(selected ? Color.brand : Color.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(selected ? Color.brand : Color.outline, lineWidth: 1))
            .foregroundStyle(selected ? Color.inverse : Color.ink)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Lays chips out in rows, wrapping when text is large or a translation is long.
struct FlowLayout: Layout {
    var spacing: CGFloat = Space.small

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = arrange(width: bounds.width, subviews: subviews).frames
        for (subview, frame) in zip(subviews, frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0 && x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return (frames, CGSize(width: widest, height: y + rowHeight))
    }
}
