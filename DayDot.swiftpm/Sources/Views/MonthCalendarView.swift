import SwiftUI

struct MonthCalendarView: View {
    let metrics: CalendarMetrics
    let events: [CountdownEvent]
    let onCreateForDate: (Date) -> Void

    @State private var monthOffset: Int = 0
    @State private var selectedDay: DayCell? = nil

    private var weekdayHeaders: [String] {
        let symbols = metrics.calendar.shortWeekdaySymbols
        let first = max(0, metrics.calendar.firstWeekday - 1)
        return Array(symbols[first...]) + Array(symbols[..<first])
    }

    var body: some View {
        let grid = metrics.monthGrid(forMonthOffset: monthOffset)
        let remainingInShownMonth = grid.cells.filter { $0.state == .remaining }.count
        let monthTitle = grid.monthDate.formatted(.dateTime.month(.wide).year())

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                BentoCard(padding: 20) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(monthTitle)
                                .font(.title2.weight(.bold))
                            Text("\(remainingInShownMonth) remaining days in view · \(grid.cells.count) days total")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        HStack(spacing: 8) {
                            Button {
                                monthOffset -= 1
                            } label: {
                                Image(systemName: "chevron.left")
                            }
                            .buttonStyle(.bordered)

                            Button("Today") {
                                monthOffset = 0
                            }
                            .buttonStyle(.bordered)

                            Button {
                                monthOffset += 1
                            } label: {
                                Image(systemName: "chevron.right")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                BentoCard(padding: 22) {
                    VStack(spacing: 14) {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 7), spacing: 10) {
                            ForEach(weekdayHeaders, id: \.self) { label in
                                Text(label.uppercased())
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity)
                            }
                        }

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 7), spacing: 10) {
                            ForEach(0..<grid.leadingBlanks, id: \.self) { _ in
                                Color.clear.frame(height: 76)
                            }

                            ForEach(grid.cells) { cell in
                                let cellEvents = eventsOn(date: cell.date)
                                monthDayTile(cell: cell, events: cellEvents)
                            }
                        }
                    }
                }

                if let selectedDay {
                    selectedDayFooter(selectedDay)
                }
            }
            .padding(24)
        }
        .navigationTitle("Calendar")
    }

    private func monthDayTile(cell: DayCell, events: [CountdownEvent]) -> some View {
        let isSelected = selectedDay?.date == cell.date
        let isToday = cell.state == .today
        let isPast = cell.state == .elapsed

        return Button {
            selectedDay = cell
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(cell.dayOfMonth)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(isToday ? .white : (isPast ? .secondary : .primary))
                        .frame(width: 28, height: 28)
                        .background {
                            if isToday {
                                Circle().fill(Color.indigo)
                            }
                        }
                    Spacer()
                    if cell.daysFromToday > 0 {
                        Text("+\(cell.daysFromToday)d")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer(minLength: 0)

                if !events.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(events.prefix(3)) { event in
                            Circle()
                                .fill(event.accentColor)
                                .frame(width: 7, height: 7)
                        }
                    }
                } else {
                    Circle()
                        .fill(isPast ? Color.primary.opacity(0.12) : Color.indigo.opacity(0.35))
                        .frame(width: 5, height: 5)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 76, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isSelected ? Color.indigo.opacity(0.12) : Color.primary.opacity(isPast ? 0.025 : 0.045))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isSelected ? Color.indigo : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private func selectedDayFooter(_ cell: DayCell) -> some View {
        let cellEvents = eventsOn(date: cell.date)
        return BentoCard(padding: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(cell.date.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
                        .font(.headline)
                    if cell.daysFromToday == 0 {
                        Text("Today · \(metrics.daysRemainingInYear) days left in \(String(metrics.year))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else if cell.daysFromToday > 0 {
                        Text("\(cell.daysFromToday) days from today")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("\(abs(cell.daysFromToday)) days ago")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if !cellEvents.isEmpty {
                        Text("Events: " + cellEvents.map(\.title).joined(separator: ", "))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.indigo)
                    }
                }
                Spacer()
                if cell.daysFromToday >= 0 {
                    Button {
                        onCreateForDate(cell.date)
                    } label: {
                        Label("Add Countdown", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                }
            }
        }
    }

    private func eventsOn(date: Date) -> [CountdownEvent] {
        events.filter { metrics.calendar.isDate($0.targetDate, inSameDayAs: date) }
    }
}
