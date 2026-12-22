import Foundation
import SwiftData
import SwiftUI

/// Visual style used to display days remaining inside a countdown card.
enum CountdownVisualStyle: String, Codable, CaseIterable, Identifiable {
    case dotGrid = "Dot Grid"
    case progressBlocks = "Blocks"
    case minimalBar = "Bar"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .dotGrid: return "circle.grid.3x3.fill"
        case .progressBlocks: return "square.grid.3x2.fill"
        case .minimalBar: return "chart.bar.xaxis"
        }
    }
}

/// High-level category for filtering and organizing countdowns.
enum CountdownCategory: String, Codable, CaseIterable, Identifiable {
    case personal = "Personal"
    case work = "Work"
    case travel = "Travel"
    case milestone = "Milestone"
    case fitness = "Fitness"

    var id: String { rawValue }

    var defaultSymbol: String {
        switch self {
        case .personal: return "sparkles"
        case .work: return "briefcase.fill"
        case .travel: return "airplane"
        case .milestone: return "flag.checkered"
        case .fitness: return "figure.run"
        }
    }

    var defaultAccentHex: String {
        switch self {
        case .personal: return "#6366F1"
        case .work: return "#0EA5E9"
        case .travel: return "#10B981"
        case .milestone: return "#F59E0B"
        case .fitness: return "#F43F5E"
        }
    }
}

/// Persistent countdown event backed by SwiftData.
@Model
final class CountdownEvent {
    var id: UUID
    var title: String
    var targetDate: Date
    var startDate: Date
    var categoryRaw: String
    var accentHex: String
    var symbolName: String
    var notes: String
    var isPinned: Bool
    var visualStyleRaw: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        targetDate: Date,
        startDate: Date = Calendar.current.startOfDay(for: Date()),
        category: CountdownCategory = .milestone,
        accentHex: String? = nil,
        symbolName: String? = nil,
        notes: String = "",
        isPinned: Bool = false,
        visualStyle: CountdownVisualStyle = .dotGrid,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.startDate = startDate
        self.categoryRaw = category.rawValue
        self.accentHex = accentHex ?? category.defaultAccentHex
        self.symbolName = symbolName ?? category.defaultSymbol
        self.notes = notes
        self.isPinned = isPinned
        self.visualStyleRaw = visualStyle.rawValue
        self.createdAt = createdAt
    }

    var category: CountdownCategory {
        get { CountdownCategory(rawValue: categoryRaw) ?? .milestone }
        set { categoryRaw = newValue.rawValue }
    }

    var visualStyle: CountdownVisualStyle {
        get { CountdownVisualStyle(rawValue: visualStyleRaw) ?? .dotGrid }
        set { visualStyleRaw = newValue.rawValue }
    }

    var accentColor: Color {
        Color(hex: accentHex) ?? .indigo
    }

    /// Number of calendar days from `referenceDate` to `targetDate`.
    /// Positive means upcoming, zero means today, negative means past.
    func daysRemaining(from referenceDate: Date = Date(), calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: referenceDate)
        let end = calendar.startOfDay(for: targetDate)
        return calendar.dateComponents([.day], from: start, to: end).day ?? 0
    }

    /// Total span in days between `startDate` and `targetDate` (minimum 1).
    func totalSpanDays(calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: startDate)
        let end = calendar.startOfDay(for: targetDate)
        let diff = calendar.dateComponents([.day], from: start, to: end).day ?? 1
        return max(1, diff)
    }

    /// Number of days elapsed since `startDate`, clamped to `[0, totalSpanDays]`.
    func daysElapsed(from referenceDate: Date = Date(), calendar: Calendar = .current) -> Int {
        let total = totalSpanDays(calendar: calendar)
        let start = calendar.startOfDay(for: startDate)
        let now = calendar.startOfDay(for: referenceDate)
        let elapsed = calendar.dateComponents([.day], from: start, to: now).day ?? 0
        return min(max(0, elapsed), total)
    }

    /// Completion fraction from `0.0` to `1.0`.
    func progress(from referenceDate: Date = Date(), calendar: Calendar = .current) -> Double {
        let total = Double(totalSpanDays(calendar: calendar))
        let elapsed = Double(daysElapsed(from: referenceDate, calendar: calendar))
        return min(max(elapsed / total, 0.0), 1.0)
    }

    func isToday(referenceDate: Date = Date(), calendar: Calendar = .current) -> Bool {
        calendar.isDate(targetDate, inSameDayAs: referenceDate)
    }

    func isPast(referenceDate: Date = Date(), calendar: Calendar = .current) -> Bool {
        daysRemaining(from: referenceDate, calendar: calendar) < 0
    }

    var formattedTargetDate: String {
        targetDate.formatted(.dateTime.month(.abbreviated).day().year())
    }

    /// Generates realistic sample countdowns anchored relative to `now` for first-launch onboarding.
    static func seedSamples(relativeTo now: Date = Date(), calendar: Calendar = .current) -> [CountdownEvent] {
        let today = calendar.startOfDay(for: now)
        func offset(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: days, to: today) ?? today
        }

        let nextYearStart: Date = {
            let year = calendar.component(.year, from: today)
            return calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) ?? offset(30)
        }()
        let thisYearStart: Date = {
            let year = calendar.component(.year, from: today)
            return calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? offset(-180)
        }()

        return [
            CountdownEvent(
                title: "New Year's Day",
                targetDate: nextYearStart,
                startDate: thisYearStart,
                category: .milestone,
                accentHex: "#F59E0B",
                symbolName: "sparkles",
                notes: "Annual reset and fresh 365-day canvas.",
                isPinned: true,
                visualStyle: .dotGrid
            ),
            CountdownEvent(
                title: "Product v2.0 Launch",
                targetDate: offset(42),
                startDate: offset(-28),
                category: .work,
                accentHex: "#0EA5E9",
                symbolName: "rocket.fill",
                notes: "Feature freeze 7 days prior, final QA pass on iPad.",
                isPinned: true,
                visualStyle: .dotGrid
            ),
            CountdownEvent(
                title: "Kyoto Autumn Trip",
                targetDate: offset(95),
                startDate: offset(-25),
                category: .travel,
                accentHex: "#10B981",
                symbolName: "airplane",
                notes: "Book rail pass and ryokan stay before 30-day mark.",
                isPinned: true,
                visualStyle: .progressBlocks
            ),
            CountdownEvent(
                title: "Half Marathon",
                targetDate: offset(68),
                startDate: offset(-22),
                category: .fitness,
                accentHex: "#F43F5E",
                symbolName: "figure.run",
                notes: "12-week aerobic base + tempo taper block.",
                isPinned: false,
                visualStyle: .dotGrid
            ),
            CountdownEvent(
                title: "Design Portfolio Refresh",
                targetDate: offset(19),
                startDate: offset(-11),
                category: .personal,
                accentHex: "#6366F1",
                symbolName: "paintbrush.fill",
                notes: "Publish 3 case studies and interactive prototypes.",
                isPinned: false,
                visualStyle: .minimalBar
            )
        ]
    }
}
