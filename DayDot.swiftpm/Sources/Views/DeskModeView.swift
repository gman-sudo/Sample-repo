import SwiftUI

/// Full-screen distraction-free iPad desk display (ideal for iPad on a stand).
struct DeskModeView: View {
    @Environment(\.dismiss) private var dismiss

    let metrics: CalendarMetrics
    let events: [CountdownEvent]
    let dotShape: DotShapeStyle
    let emphasis: DotEmphasisMode

    /// Index `0` represents the current Year; indices `1...` represent countdown events.
    @State private var activeIndex: Int = 0
    @State private var selectedCell: DayCell? = nil

    private var activeEvent: CountdownEvent? {
        guard activeIndex > 0, activeIndex - 1 < events.count else { return nil }
        return events[activeIndex - 1]
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { clock in
            ZStack {
                Color(red: 0.04, green: 0.045, blue: 0.06)
                    .ignoresSafeArea()

                VStack(spacing: 32) {
                    topBar(now: clock.date)
                    Spacer()
                    mainDisplay
                    Spacer()
                    bottomSwitcher
                }
                .padding(36)
            }
            .preferredColorScheme(.dark)
            .statusBarHidden(true)
        }
    }

    private func topBar(now: Date) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(now.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.72))
                Text(now.formatted(.dateTime.hour().minute().second()))
                    .font(.title2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.white)
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Label("Exit Desk Mode", systemImage: "xmark")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.12), in: Capsule())
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var mainDisplay: some View {
        if let event = activeEvent {
            let remaining = max(0, event.daysRemaining(from: metrics.referenceDate))
            let total = event.totalSpanDays()
            let elapsed = event.daysElapsed(from: metrics.referenceDate)
            let pct = Int((event.progress(from: metrics.referenceDate) * 100).rounded())

            VStack(spacing: 24) {
                Label(event.title, systemImage: event.symbolName)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(event.accentColor)

                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(remaining)")
                        .font(.system(size: 120, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text(remaining == 1 ? "day left" : "days left")
                        .font(.largeTitle.weight(.medium))
                        .foregroundStyle(.white.opacity(0.6))
                }

                ProportionalDotGrid(
                    totalUnits: total,
                    elapsedUnits: elapsed,
                    accentColor: event.accentColor,
                    columns: 24,
                    dotSize: 11,
                    spacing: 7,
                    maxDots: 120,
                    emphasis: emphasis
                )

                Text("\(event.formattedTargetDate) · \(pct)% elapsed")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.55))
            }
        } else {
            VStack(spacing: 24) {
                Text("\(String(metrics.year)) REMAINING")
                    .font(.caption.weight(.bold))
                    .tracking(2.2)
                    .foregroundStyle(.indigo)

                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(metrics.daysRemainingInYear)")
                        .font(.system(size: 120, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("days left")
                        .font(.largeTitle.weight(.medium))
                        .foregroundStyle(.white.opacity(0.6))
                }

                DayDotMatrixGrid(
                    cells: metrics.yearDayCells(),
                    columnsCount: 37,
                    dotSize: 10,
                    spacing: 6,
                    shape: dotShape,
                    emphasis: emphasis,
                    accentColor: .indigo,
                    selectedCell: $selectedCell
                )

                Text("Day \(metrics.dayOfYear) of \(metrics.totalDaysInYear) · \(metrics.yearProgress.percentElapsed)% elapsed")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
    }

    private var bottomSwitcher: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                switcherPill(title: "\(metrics.year) Year", isActive: activeIndex == 0, accent: .indigo) {
                    withAnimation(.snappy) { activeIndex = 0 }
                }

                ForEach(Array(events.enumerated()), id: \.element.id) { idx, event in
                    switcherPill(
                        title: event.title,
                        isActive: activeIndex == idx + 1,
                        accent: event.accentColor
                    ) {
                        withAnimation(.snappy) { activeIndex = idx + 1 }
                    }
                }
            }
        }
    }

    private func switcherPill(title: String, isActive: Bool, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Circle()
                    .fill(accent)
                    .frame(width: 7, height: 7)
                Text(title)
                    .font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? Color.white.opacity(0.2) : Color.white.opacity(0.07))
            )
            .foregroundStyle(isActive ? .white : .white.opacity(0.65))
        }
        .buttonStyle(.plain)
    }
}
