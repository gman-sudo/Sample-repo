import SwiftUI

struct YearMatrixView: View {
    let metrics: CalendarMetrics
    let events: [CountdownEvent]
    @Binding var dotShape: String
    @Binding var emphasis: String
    let onCreateForDate: (Date) -> Void

    @State private var layout: YearMatrixLayout = .monthlyBento
    @State private var selectedCell: DayCell?

    private var resolvedShape: DotShapeStyle {
        DotShapeStyle(rawValue: dotShape) ?? .circle
    }

    private var resolvedEmphasis: DotEmphasisMode {
        DotEmphasisMode(rawValue: emphasis) ?? .remainingLit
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
                headerControls

                if let selectedCell {
                    selectedDayBanner(selectedCell)
                }

                switch layout {
                case .continuous:
                    continuousStreamCard
                case .monthlyBento:
                    monthlyBentoGrid
                case .weekColumns:
                    weekColumnsCard
                }
            }
            .padding(24)
        }
        .navigationTitle("Year Matrix")
    }

    private var headerControls: some View {
        BentoCard(padding: 18) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(String(metrics.year)) Visual Timeline")
                        .font(.headline)
                    Text("\(metrics.dayOfYear) elapsed · \(metrics.daysRemainingInYear) remaining · \(metrics.yearProgress.percentRemaining)% left")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                Spacer()

                Picker("Layout", selection: $layout) {
                    ForEach(YearMatrixLayout.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 340)
            }
        }
    }

    private func selectedDayBanner(_ cell: DayCell) -> some View {
        let dayEvents = eventDayMap[cell.dayOfYear] ?? []
        return BentoCard(padding: 16) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(cell.date.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
                        .font(.headline)
                    Text("Day \(cell.dayOfYear) of \(metrics.totalDaysInYear) · \(relativeLabel(for: cell.daysFromToday))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if !dayEvents.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(dayEvents) { ev in
                                StatusPill(text: ev.title, color: ev.accentColor)
                            }
                        }
                        .padding(.top, 4)
                    }
                }
                Spacer()
                if cell.daysFromToday >= 0 {
                    Button {
                        onCreateForDate(cell.date)
                    } label: {
                        Label("Countdown to Date", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
                }
                Button("Clear") {
                    selectedCell = nil
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var continuousStreamCard: some View {
        BentoCard(padding: 24) {
            GeometryReader { proxy in
                let dotSize: CGFloat = 14
                let spacing: CGFloat = 8
                let cols = max(14, Int((proxy.size.width + spacing) / (dotSize + spacing)))

                DayDotMatrixGrid(
                    cells: metrics.yearDayCells(),
                    columnsCount: cols,
                    dotSize: dotSize,
                    spacing: spacing,
                    shape: resolvedShape,
                    emphasis: resolvedEmphasis,
                    accentColor: .indigo,
                    eventDayMap: eventDayMap,
                    selectedCell: $selectedCell
                )
            }
            .frame(minHeight: 340)
        }
    }

    private var monthlyBentoGrid: some View {
        let columns = [GridItem(.adaptive(minimum: 220), spacing: 16)]
        let months = metrics.yearDayCellsByMonth()

        return LazyVGrid(columns: columns, spacing: 16) {
            ForEach(months, id: \.month) { bucket in
                let remainingInMonth = bucket.cells.filter { $0.state == .remaining }.count
                let isCurrentMonth = bucket.month == metrics.month

                BentoCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(bucket.name)
                                .font(.headline)
                                .foregroundStyle(isCurrentMonth ? .indigo : .primary)
                            Spacer()
                            Text("\(remainingInMonth)d left")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        DayDotMatrixGrid(
                            cells: bucket.cells,
                            columnsCount: 7,
                            dotSize: 13,
                            spacing: 7,
                            shape: resolvedShape,
                            emphasis: resolvedEmphasis,
                            accentColor: .indigo,
                            eventDayMap: eventDayMap,
                            selectedCell: $selectedCell
                        )
                    }
                }
            }
        }
    }

    private var weekColumnsCard: some View {
        let cells = metrics.yearDayCells()
        let weeks: [[DayCell]] = stride(from: 0, to: cells.count, by: 7).map { idx in
            Array(cells[idx..<min(idx + 7, cells.count)])
        }

        return BentoCard(padding: 22) {
            VStack(alignment: .leading, spacing: 14) {
                Text("52-Week Horizontal Matrix")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 6) {
                        ForEach(Array(weeks.enumerated()), id: \.offset) { weekIndex, weekCells in
                            VStack(spacing: 6) {
                                ForEach(weekCells) { cell in
                                    let eventsForDay = eventDayMap[cell.dayOfYear] ?? []
                                    Circle()
                                        .fill(weekDotColor(cell: cell, events: eventsForDay))
                                        .frame(width: 12, height: 12)
                                        .overlay {
                                            if cell.state == .today {
                                                Circle().strokeBorder(.indigo, lineWidth: 2).scaleEffect(1.35)
                                            }
                                        }
                                        .onTapGesture {
                                            selectedCell = cell
                                        }
                                }
                                if weekIndex % 4 == 0 {
                                    Text("W\(weekIndex + 1)")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
    }

    private func weekDotColor(cell: DayCell, events: [CountdownEvent]) -> Color {
        if cell.state == .today { return .indigo }
        if let first = events.first { return first.accentColor }
        switch resolvedEmphasis {
        case .remainingLit:
            return cell.state == .remaining ? Color.primary.opacity(0.85) : Color.primary.opacity(0.14)
        case .elapsedFilled:
            return cell.state == .elapsed ? Color.primary.opacity(0.85) : Color.primary.opacity(0.14)
        }
    }

    private func relativeLabel(for days: Int) -> String {
        if days == 0 { return "Today" }
        if days > 0 { return "In \(days) days" }
        return "\(abs(days)) days ago"
    }
}
