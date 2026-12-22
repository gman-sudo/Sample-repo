import SwiftUI

/// Visual dot rendering shape for matrix displays.
enum DotShapeStyle: String, CaseIterable, Identifiable {
    case circle = "Dots"
    case roundedSquare = "Squares"
    case capsule = "Ticks"

    var id: String { rawValue }
}

/// Dot emphasis mode: fill days already passed or illuminate days remaining.
enum DotEmphasisMode: String, CaseIterable, Identifiable {
    case remainingLit = "Remaining Lit"
    case elapsedFilled = "Elapsed Filled"

    var id: String { rawValue }
}

/// Layout options for the dedicated Year Matrix screen.
enum YearMatrixLayout: String, CaseIterable, Identifiable {
    case continuous = "365 Stream"
    case monthlyBento = "12 Months"
    case weekColumns = "52 Weeks"

    var id: String { rawValue }
}

/// Curated accent palette inspired by hardware desk displays and iPadOS system colors.
struct DayDotTheme {
    static let paletteHexes: [(name: String, hex: String)] = [
        ("Indigo", "#6366F1"),
        ("Sky", "#0EA5E9"),
        ("Emerald", "#10B981"),
        ("Amber", "#F59E0B"),
        ("Rose", "#F43F5E"),
        ("Violet", "#8B5CF6"),
        ("Orange", "#F97316"),
        ("Teal", "#14B8A6")
    ]

    static let symbolChoices: [String] = [
        "sparkles", "flag.checkered", "rocket.fill", "airplane",
        "figure.run", "calendar", "graduationcap.fill", "gift.fill",
        "heart.fill", "paintbrush.fill", "music.note", "sun.max.fill",
        "mountain.2.fill", "briefcase.fill", "book.fill", "star.fill"
    ]

    static func canvasBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.055, green: 0.06, blue: 0.075)
            : Color(red: 0.96, green: 0.962, blue: 0.972)
    }

    static func cardBackground(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.10, green: 0.108, blue: 0.128)
            : Color.white
    }

    static func cardBorder(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.08)
            : Color.black.opacity(0.06)
    }

    static func mutedDot(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.14)
            : Color.black.opacity(0.11)
    }

    static func brightDot(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.88)
            : Color(red: 0.12, green: 0.14, blue: 0.18)
    }
}

extension Color {
    /// Initializes a SwiftUI `Color` from a `#RRGGBB` or `RRGGBB` hex string.
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else {
            return nil
        }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
