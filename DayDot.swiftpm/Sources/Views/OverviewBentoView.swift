import SwiftUI

struct OverviewBentoView: View {
    let metrics: CalendarMetrics
    let events: [CountdownEvent]
    let dotShape: DotShapeStyle
    let emphasis: DotEmphasisMode
    let onCreateForDate: (Date) -> Void
    let onEditEvent: (CountdownEvent) -> Void
    let onOpenYearMatrix: () -> Void

    @State private var selectedCell: DayCell?

    private var pinnedEvents: [CountdownEvent] {
        let pinned = events.filter { $0.isPinned }
        return pinned.isEmpty ? Array(events.prefix(3)) : pinned
    }

    private var eventDayMap: [Int: [CountdownEvent]] {
        let calendar = metrics.calendar
        var map: [Int: [CountdownEvent]] = [:]
        for event in events {
            guard calendar.component(.year, from: event.targetDate) == metrics.year,
                  let doy = calendar.ordinality(of: .day, in: .year, for: event.targetDate) else {
                continue
            }
            map[doy, default: []].append(event)
        }
        return map
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                heroYearCard
                periodBentoRow
                pinnedCountdownsSection
            }
            .padding(24)
        }
        .navigationTitle("Overview")
    }

    // MARK: - Hero Year Bento Card

    private var heroYearCard: some View {
        BentoCard(padding: 24) {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(metrics.referenceDate.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)

                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(metrics.daysRemainingInYear)")
                                .font(.system(size: 56, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text("days left in \(String(metrics.year))")
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 8) {
                        StatusPill(text: "\(metrics.yearProgress.percentElapsed)% elapsed", color: .indigo)
                        Button("Expand Matrix") {
                            onOpenYearMatrix()
                        }
                        .font(.caption.weight(.semibold))
                        .buttonStyle(.borderless)
                    }
                }

                GeometryReader { proxy in
                    let dotSize: CGFloat = proxy.size.width > 720 ? 11 : 9
                    let spacing: CGFloat = proxy.size.width > 720 ? 7 : 5.5
                    let cols = max(15, Int((proxy.size.width + spacing) / (dotSize + spacing)))

                    DayDotMatrixGrid(
                        cells: metrics.yearDayCells(),
                        columnsCount: cols,
                        dotSize: dotSize,
                        spacing: spacing,
                        shape: dotShape,
                        emphasis: emphasis,
                        accentColor: .indigo,
                        eventDayMap: eventDayMap,
                        selectedCell: $selectedCell
                    )
                }
                .frame(minHeight: 175)

                if let cell = selectedCell {
                    selectedDayInspector(cell)
                } else {
                    HStack(spacing: 16) {
                        legendItem(label: "Elapsed (\(metrics.dayOfYear))", opacity: emphasis == .elapsedFilled ? 0.9 : 0.2)
                        legendItem(label: "Today", color: .indigo)
                        legendItem(label: "Remaining (\(metrics.daysRemainingInYear))", opacity: emphasis == .remainingLit ? 0.9 : 0.2)
                        Spacer()
                        Text("Tap any dot to inspect or schedule")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func selectedDayInspector(_ cell: DayCell) -> some View {
        let dayEvents = eventDayMap[cell.dayOfYear] ?? []
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(cell.date.formatted(.dateTime.weekday(.abbreviated).month(.wide).day().year()))
                    .font(.subheadline.weight(.semibold))
                Text(inspectorDetail(for: cell, events: dayEvents))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if cell.daysFromToday >= 0 {
                Button {
                    onCreateForDate(cell.date)
                } label: {
                    Label("Add Countdown", systemImage: "plus.circle.fill")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(.indigo)
            }
            Button {
                selectedCell = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(Color.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func inspectorDetail(for cell: DayCell, events: [CountdownEvent]) -> String {
        let relative: String = if cell.daysFromToday == 0 {
            "Today · Day \(cell.dayOfYear) of \(metrics.totalDaysInYear)"
        } else if cell.daysFromToday > 0 {
            "In \(cell.daysFromToday) days · Day \(cell.dayOfYear) of \(metrics.totalDaysInYear)"
        } else {
            "\(abs(cell.daysFromToday)) days ago · Day \(cell.dayOfYear) of \(metrics.totalDaysInYear)"
        }
        if events.isEmpty { return relative }
        let titles = events.map(\.title).joined(separator: ", ")
        return "\(relative) · \(titles)"
    }

    private func legendItem(label: String, color: Color = .primary, opacity: Double = 1.0) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color.opacity(opacity))
                .frame(width: 8, height: 8)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Period Bento Row

    private var periodBentoRow: some View {
        let columns = [GridItem(.adaptive(minimum: 220), spacing: 16)]
        let todayTime = metrics.timeLeftToday

        return LazyVGrid(columns: columns, spacing: 16) {
            periodCard(
                progress: metrics.monthProgress,
                accent: .cyan,
                dotColumns: 10
            )
            periodCard(
                progress: metrics.quarterProgress,
                accent: .emeraldTint,
                dotColumns: 15
            )
            periodCard(
                progress: metrics.weekProgress,
                accent: .orange,
                dotColumns: 7
            )
            BentoCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Today")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        StatusPill(text: "\(Int((todayTime.fractionElapsed * 100).rounded()))%", color: .pink)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(todayTime.hours)h \(todayTime.minutes)m")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("left")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    ProportionalDotGrid(
                        totalUnits: 24,
                        elapsedUnits: max(0, 24 - todayTime.hours),
                        accentColor: .pink,
                        columns: 12,
                        dotSize: 8,
                        spacing: 5,
                        maxDots: 24,
                        emphasis: emphasis
                    )
                    Text("24-hour visual progress")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func periodCard(progress: PeriodProgress, accent: Color, dotColumns: Int) -> some View {
        BentoCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(progress.label)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    StatusPill(text: "\(progress.percentElapsed)%", color: accent)
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(progress.remainingDays)")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text(progress.remainingDays == 1 ? "day left" : "days left")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                ProportionalDotGrid(
                    totalUnits: progress.totalDays,
                    elapsedUnits: progress.elapsedDays,
                    accentColor: accent,
                    columns: dotColumns,
                    dotSize: 7.5,
                    spacing: 4.5,
                    maxDots: 92,
                    emphasis: emphasis
                )

                Text(progress.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Pinned Countdowns

    private var pinnedCountdownsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Pinned Countdowns")
                    .font(.title3.weight(.bold))
                Spacer()
                Text("\(events.count) total")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            let columns = [GridItem(.adaptive(minimum: 280), spacing: 16)]
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(pinnedEvents) { event in
                    CountdownBentoCard(
                        event: event,
                        referenceDate: metrics.referenceDate,
                        emphasis: emphasis,
                        onTap: { onEditEvent(event) }
                    )
                }
            }
        }
    }
}

/// Visual bento card representing a single custom countdown with its proportional dot grid.
struct CountdownBentoCard: View {
    let event: CountdownEvent
    let referenceDate: Date
    let emphasis: DotEmphasisMode
    let onTap: () -> Void

    var body: some View {
        let remaining = event.daysRemaining(from: referenceDate)
        let total = event.totalSpanDays()
        let elapsed = event.daysElapsed(from: referenceDate)
        let pct = Int((event.progress(from: referenceDate) * 100).rounded())

        Button(action: onTap) {
            BentoCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Label(event.category.rawValue, systemImage: event.symbolName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(event.accentColor)
                        Spacer()
                        if event.isPinned {
                            Image(systemName: "pin.fill")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        StatusPill(text: "\(pct)%", color: event.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(event.formattedTargetDate)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(remaining >= 0 ? "\(remaining)" : "\(abs(remaining))")
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                        Text(countdownUnitText(remaining))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    ProportionalDotGrid(
                        totalUnits: total,
                        elapsedUnits: elapsed,
                        accentColor: event.accentColor,
                        columns: 16,
                        dotSize: 6.5,
                        spacing: 4,
                        maxDots: 80,
                        emphasis: emphasis
                    )
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func countdownUnitText(_ remaining: Int) -> String {
        if remaining == 0 { return "today" }
        if remaining == 1 { return "day left" }
        if remaining > 1 { return "days left" }
        return remaining == -1 ? "day ago" : "days ago"
    }
}

private extension Color {
    static let emeraldTint = Color(red: 0.06, green: 0.73, blue: 0.51)
}
