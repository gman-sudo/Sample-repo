import SwiftUI

/// Drop-in SwiftUI widget views for an iPadOS WidgetKit Extension (Small / Medium / Large).
/// Share `CalendarMetrics.swift` and `DotMatrixView.swift` with your Widget Extension target
/// and render these views inside your `TimelineProvider` widget entry view.
struct YearDaysLeftSmallWidgetView: View {
    let metrics: CalendarMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(String(metrics.year))")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.indigo)
                Spacer()
                Text("\(metrics.yearProgress.percentElapsed)%")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(metrics.daysRemainingInYear)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("left")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ProportionalDotGrid(
                totalUnits: metrics.totalDaysInYear,
                elapsedUnits: metrics.dayOfYear,
                accentColor: .indigo,
                columns: 12,
                dotSize: 5,
                spacing: 3,
                maxDots: 60,
                emphasis: .remainingLit
            )
        }
        .padding(14)
    }
}

struct YearDaysLeftMediumWidgetView: View {
    let metrics: CalendarMetrics
    let nextCountdownTitle: String
    let nextCountdownDaysLeft: Int

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(String(metrics.year)) LEFT")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.indigo)
                Text("\(metrics.daysRemainingInYear)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("days · \(metrics.yearProgress.percentRemaining)%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(nextCountdownTitle): \(nextCountdownDaysLeft)d")
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
            }

            ProportionalDotGrid(
                totalUnits: metrics.totalDaysInYear,
                elapsedUnits: metrics.dayOfYear,
                accentColor: .indigo,
                columns: 14,
                dotSize: 6,
                spacing: 3.5,
                maxDots: 84,
                emphasis: .remainingLit
            )
        }
        .padding(16)
    }
}
