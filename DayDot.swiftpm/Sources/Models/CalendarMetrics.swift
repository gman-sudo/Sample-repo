import Foundation

/// Temporal state of a single day cell relative to the active reference date.
enum DayState: Equatable {
    case elapsed
    case today
    case remaining
}

/// Representation of a single calendar day inside year, month, or countdown grids.
struct DayCell: Identifiable, Equatable {
    let id: Int
    let date: Date
    let dayOfYear: Int
    let month: Int
    let dayOfMonth: Int
    let weekday: Int // 1 = Sunday ... 7 = Saturday
    let state: DayState
    let daysFromToday: Int
}

/// Aggregated metrics for a period (year, quarter, month, or week).
struct PeriodProgress: Equatable {
    let label: String
    let subtitle: String
    let totalDays: Int
    let elapsedDays: Int
    let remainingDays: Int

    var fractionElapsed: Double {
        guard totalDays > 0 else { return 0 }
        return min(max(Double(elapsedDays) / Double(totalDays), 0), 1)
    }

    var percentElapsed: Int {
        Int((fractionElapsed * 100).rounded())
    }

    var percentRemaining: Int {
        max(0, 100 - percentElapsed)
    }
}

/// Pure date math engine powering DayDot's dot matrices, bento cards, and month views.
struct CalendarMetrics {
    let referenceDate: Date
    let calendar: Calendar

    init(referenceDate: Date = Date(), calendar: Calendar = .current) {
        self.referenceDate = referenceDate
        self.calendar = calendar
    }

    var year: Int {
        calendar.component(.year, from: referenceDate)
    }

    var month: Int {
        calendar.component(.month, from: referenceDate)
    }

    var dayOfMonth: Int {
        calendar.component(.day, from: referenceDate)
    }

    var startOfToday: Date {
        calendar.startOfDay(for: referenceDate)
    }

    var totalDaysInYear: Int {
        calendar.range(of: .day, in: .year, for: referenceDate)?.count ?? 365
    }

    var dayOfYear: Int {
        calendar.ordinality(of: .day, in: .year, for: referenceDate) ?? 1
    }

    /// Number of full days left after today in the current year.
    var daysRemainingInYear: Int {
        max(0, totalDaysInYear - dayOfYear)
    }

    var yearProgress: PeriodProgress {
        PeriodProgress(
            label: "\(year)",
            subtitle: "Day \(dayOfYear) of \(totalDaysInYear)",
            totalDays: totalDaysInYear,
            elapsedDays: dayOfYear,
            remainingDays: daysRemainingInYear
        )
    }

    var monthProgress: PeriodProgress {
        let total = calendar.range(of: .day, in: .month, for: referenceDate)?.count ?? 30
        let elapsed = dayOfMonth
        let remaining = max(0, total - elapsed)
        let monthName = referenceDate.formatted(.dateTime.month(.wide))
        return PeriodProgress(
            label: monthName,
            subtitle: "Day \(elapsed) of \(total)",
            totalDays: total,
            elapsedDays: elapsed,
            remainingDays: remaining
        )
    }

    var quarterProgress: PeriodProgress {
        let quarterIndex = (month - 1) / 3 // 0..3
        let startMonth = quarterIndex * 3 + 1
        let start = calendar.date(from: DateComponents(year: year, month: startMonth, day: 1)) ?? startOfToday
        let nextQuarterStart = calendar.date(byAdding: .month, value: 3, to: start) ?? startOfToday
        let total = max(1, calendar.dateComponents([.day], from: start, to: nextQuarterStart).day ?? 90)
        let elapsed = min(total, max(1, (calendar.dateComponents([.day], from: start, to: startOfToday).day ?? 0) + 1))
        let remaining = max(0, total - elapsed)
        return PeriodProgress(
            label: "Q\(quarterIndex + 1) \(year)",
            subtitle: "\(remaining)d left in quarter",
            totalDays: total,
            elapsedDays: elapsed,
            remainingDays: remaining
        )
    }

    var weekProgress: PeriodProgress {
        let weekday = calendar.component(.weekday, from: referenceDate)
        let firstWeekday = calendar.firstWeekday
        let elapsed = ((weekday - firstWeekday + 7) % 7) + 1
        let remaining = max(0, 7 - elapsed)
        let weekOfYear = calendar.component(.weekOfYear, from: referenceDate)
        return PeriodProgress(
            label: "Week \(weekOfYear)",
            subtitle: "\(remaining)d left this week",
            totalDays: 7,
            elapsedDays: elapsed,
            remainingDays: remaining
        )
    }

    /// Remaining hours and minutes left in the current calendar day.
    var timeLeftToday: (hours: Int, minutes: Int, fractionElapsed: Double) {
        let start = startOfToday
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let remainingSeconds = max(0, tomorrow.timeIntervalSince(referenceDate))
        let totalSeconds = max(1, tomorrow.timeIntervalSince(start))
        let hours = Int(remainingSeconds) / 3600
        let minutes = (Int(remainingSeconds) % 3600) / 60
        let fractionElapsed = min(max(1.0 - (remainingSeconds / totalSeconds), 0), 1)
        return (hours, minutes, fractionElapsed)
    }

    /// Builds every day cell for the entire current year (365 or 366 entries).
    func yearDayCells() -> [DayCell] {
        guard let jan1 = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) else {
            return []
        }
        let today = startOfToday
        let total = totalDaysInYear
        return (0..<total).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: jan1) else {
                return nil
            }
            let diff = calendar.dateComponents([.day], from: today, to: date).day ?? 0
            let state: DayState = diff < 0 ? .elapsed : (diff == 0 ? .today : .remaining)
            return DayCell(
                id: offset + 1,
                date: date,
                dayOfYear: offset + 1,
                month: calendar.component(.month, from: date),
                dayOfMonth: calendar.component(.day, from: date),
                weekday: calendar.component(.weekday, from: date),
                state: state,
                daysFromToday: diff
            )
        }
    }

    /// Returns day cells grouped into 12 month buckets (`1...12`).
    func yearDayCellsByMonth() -> [(month: Int, name: String, cells: [DayCell])] {
        let cells = yearDayCells()
        let symbols = calendar.shortMonthSymbols
        return (1...12).map { m in
            let name = (m - 1 < symbols.count) ? symbols[m - 1] : "M\(m)"
            return (month: m, name: name, cells: cells.filter { $0.month == m })
        }
    }

    /// Builds the day cells and leading blank padding count for a specific month.
    func monthGrid(forMonthOffset offset: Int) -> (monthDate: Date, leadingBlanks: Int, cells: [DayCell]) {
        guard let baseMonthStart = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let targetMonthStart = calendar.date(byAdding: .month, value: offset, to: baseMonthStart),
              let daysRange = calendar.range(of: .day, in: .month, for: targetMonthStart) else {
            return (startOfToday, 0, [])
        }
        let firstWeekdayOfMonth = calendar.component(.weekday, from: targetMonthStart)
        let leadingBlanks = (firstWeekdayOfMonth - calendar.firstWeekday + 7) % 7
        let today = startOfToday

        let cells: [DayCell] = daysRange.compactMap { day -> DayCell? in
            guard let date = calendar.date(byAdding: .day, value: day - 1, to: targetMonthStart) else {
                return nil
            }
            let diff = calendar.dateComponents([.day], from: today, to: date).day ?? 0
            let state: DayState = diff < 0 ? .elapsed : (diff == 0 ? .today : .remaining)
            return DayCell(
                id: day,
                date: date,
                dayOfYear: calendar.ordinality(of: .day, in: .year, for: date) ?? day,
                month: calendar.component(.month, from: date),
                dayOfMonth: day,
                weekday: calendar.component(.weekday, from: date),
                state: state,
                daysFromToday: diff
            )
        }

        return (targetMonthStart, leadingBlanks, cells)
    }
}
