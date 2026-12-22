import SwiftUI

/// Interactive dot matrix rendering an array of `DayCell` items with today highlight,
/// event halos, and tap selection.
struct DayDotMatrixGrid: View {
    @Environment(\.colorScheme) private var colorScheme

    let cells: [DayCell]
    let columnsCount: Int
    let dotSize: CGFloat
    let spacing: CGFloat
    let shape: DotShapeStyle
    let emphasis: DotEmphasisMode
    let accentColor: Color
    var eventDayMap: [Int: [CountdownEvent]] = [:]
    @Binding var selectedCell: DayCell?

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.fixed(dotSize), spacing: spacing), count: max(1, columnsCount))
    }

    var body: some View {
        LazyVGrid(columns: gridColumns, alignment: .leading, spacing: spacing) {
            ForEach(cells) { cell in
                let attachedEvents = eventDayMap[cell.dayOfYear] ?? []
                let isSelected = selectedCell?.id == cell.id

                dotBody(for: cell, events: attachedEvents, isSelected: isSelected)
                    .frame(width: dotSize, height: dotSize)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedCell = (selectedCell?.id == cell.id) ? nil : cell
                        }
                    }
                    .accessibilityLabel(accessibilityText(for: cell, events: attachedEvents))
            }
        }
    }

    @ViewBuilder
    private func dotBody(for cell: DayCell, events: [CountdownEvent], isSelected: Bool) -> some View {
        let fillColor = resolveFill(for: cell, events: events)
        let isToday = cell.state == .today
        let hasEvent = !events.isEmpty

        ZStack {
            dotShapeView(fill: fillColor)

            if isToday {
                Circle()
                    .strokeBorder(accentColor, lineWidth: max(1.5, dotSize * 0.18))
                    .scaleEffect(1.38)
            } else if isSelected {
                Circle()
                    .strokeBorder(Color.primary, lineWidth: 1.5)
                    .scaleEffect(1.35)
            } else if hasEvent {
                Circle()
                    .strokeBorder(events[0].accentColor, lineWidth: 1.2)
                    .scaleEffect(1.28)
            }
        }
    }

    @ViewBuilder
    private func dotShapeView(fill: Color) -> some View {
        switch shape {
        case .circle:
            Circle().fill(fill)
        case .roundedSquare:
            RoundedRectangle(cornerRadius: max(2, dotSize * 0.28), style: .continuous).fill(fill)
        case .capsule:
            Capsule(style: .continuous)
                .fill(fill)
                .frame(width: max(3, dotSize * 0.45), height: dotSize)
        }
    }

    private func resolveFill(for cell: DayCell, events: [CountdownEvent]) -> Color {
        if cell.state == .today {
            return accentColor
        }
        if let firstEvent = events.first {
            return firstEvent.accentColor
        }
        switch emphasis {
        case .remainingLit:
            return cell.state == .remaining
                ? DayDotTheme.brightDot(for: colorScheme)
                : DayDotTheme.mutedDot(for: colorScheme)
        case .elapsedFilled:
            return cell.state == .elapsed
                ? DayDotTheme.brightDot(for: colorScheme)
                : DayDotTheme.mutedDot(for: colorScheme)
        }
    }

    private func accessibilityText(for cell: DayCell, events: [CountdownEvent]) -> String {
        let dateStr = cell.date.formatted(.dateTime.month(.abbreviated).day())
        let stateStr: String = switch cell.state {
        case .elapsed: "past"
        case .today: "today"
        case .remaining: "in \(cell.daysFromToday) days"
        }
        if let first = events.first {
            return "\(dateStr), \(stateStr), event \(first.title)"
        }
        return "\(dateStr), \(stateStr)"
    }
}

/// Compact proportional dot grid for individual countdown cards or period metrics.
/// Scales spans above `maxDots` smoothly while preserving exact elapsed/remaining ratios.
struct ProportionalDotGrid: View {
    @Environment(\.colorScheme) private var colorScheme

    let totalUnits: Int
    let elapsedUnits: Int
    let accentColor: Color
    var columns: Int = 14
    var dotSize: CGFloat = 7
    var spacing: CGFloat = 4.5
    var maxDots: Int = 84
    var emphasis: DotEmphasisMode = .remainingLit

    private var renderedTotal: Int {
        min(max(1, totalUnits), maxDots)
    }

    private var renderedElapsed: Int {
        guard totalUnits > 0 else { return 0 }
        let ratio = Double(min(max(0, elapsedUnits), totalUnits)) / Double(totalUnits)
        return Int((ratio * Double(renderedTotal)).rounded(.down))
    }

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.fixed(dotSize), spacing: spacing), count: max(1, columns))
    }

    var body: some View {
        LazyVGrid(columns: gridColumns, alignment: .leading, spacing: spacing) {
            ForEach(0..<renderedTotal, id: \.self) { index in
                let isCurrent = index == min(renderedElapsed, renderedTotal - 1) && elapsedUnits < totalUnits
                let isElapsed = index < renderedElapsed

                Circle()
                    .fill(dotColor(isElapsed: isElapsed, isCurrent: isCurrent))
                    .frame(width: dotSize, height: dotSize)
                    .overlay {
                        if isCurrent {
                            Circle()
                                .strokeBorder(accentColor, lineWidth: 1.4)
                                .scaleEffect(1.4)
                        }
                    }
            }
        }
    }

    private func dotColor(isElapsed: Bool, isCurrent: Bool) -> Color {
        if isCurrent {
            return accentColor
        }
        switch emphasis {
        case .remainingLit:
            return isElapsed ? DayDotTheme.mutedDot(for: colorScheme) : accentColor.opacity(0.85)
        case .elapsedFilled:
            return isElapsed ? accentColor.opacity(0.9) : DayDotTheme.mutedDot(for: colorScheme)
        }
    }
}
