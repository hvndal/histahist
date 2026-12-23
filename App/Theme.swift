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

    static let page = Color(light: 0xDDF0EA, dark: 0x0E1815)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1A2925)
    static let ink = Color(light: 0x14201C, dark: 0xEAF4F0)
    static let muted = Color(light: 0x33433E, dark: 0xB4C7C0)
    static let brand = Color(light: 0x0F5F58, dark: 0x7FD3C4)
    static let outline = Color(light: 0x14201C, dark: 0x74948A)
    static let shade = Color(light: 0x14201C, dark: 0x050A09)
    /// Text on an ink-filled control.
    static let inverse = Color(light: 0xFFFFFF, dark: 0x14201C)
    static let warning = Color(light: 0x7F1D1D, dark: 0xFCA5A5)
}

enum Space {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let page: CGFloat = 20
}

enum Radius {
    static let control: CGFloat = 16
    static let card: CGFloat = 20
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

/// The bold outline and offset shadow shared by cards and buttons.
private struct Outlined: ViewModifier {
    let fill: Color
    let radius: CGFloat
    let depth: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(fill, in: shape)
            .overlay(shape.strokeBorder(Color.outline, lineWidth: 2))
            .background(shape.fill(Color.shade).offset(y: depth))
            .padding(.bottom, depth)
    }
}

extension View {
    func outlined(fill: Color = .surface, radius: CGFloat = Radius.card, depth: CGFloat = 4) -> some View {
        modifier(Outlined(fill: fill, radius: radius, depth: depth))
    }

    func card() -> some View {
        frame(maxWidth: .infinity, alignment: .leading).padding(Space.large).outlined()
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
        .background(Color.page)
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
            .font(primary ? .headline : .subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, Space.small).padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: primary ? 52 : 44)
            .foregroundStyle(primary ? Color.inverse : Color.ink)
            .outlined(fill: primary ? .ink : .surface, radius: Radius.control, depth: pressed ? 1 : 3)
            .offset(y: pressed && !reduceMotion ? 2 : 0)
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
            .background(selected ? Color.ink : Color.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.outline, lineWidth: 2))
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
