import SwiftData
import SwiftUI

struct CountdownsView: View {
    @Environment(\.modelContext) private var modelContext

    let metrics: CalendarMetrics
    let events: [CountdownEvent]
    let emphasis: DotEmphasisMode
    let onCreateNew: () -> Void
    let onEditEvent: (CountdownEvent) -> Void

    @State private var selectedCategory: CountdownCategory? = nil
    @State private var selectedEvent: CountdownEvent? = nil

    private var filteredEvents: [CountdownEvent] {
        events
            .filter { selectedCategory == nil || $0.category == selectedCategory }
            .sorted { lhs, rhs in
                if lhs.isPinned != rhs.isPinned { return lhs.isPinned }
                return lhs.targetDate < rhs.targetDate
            }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                categoryFilterBar

                if filteredEvents.isEmpty {
                    emptyStateCard
                } else {
                    if let spotlight = selectedEvent ?? filteredEvents.first {
                        spotlightDetailCard(spotlight)
                    }

                    let columns = [GridItem(.adaptive(minimum: 290), spacing: 16)]
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(filteredEvents) { event in
                            CountdownBentoCard(
                                event: event,
                                referenceDate: metrics.referenceDate,
                                emphasis: emphasis,
                                onTap: { selectedEvent = event }
                            )
                            .contextMenu {
                                Button {
                                    event.isPinned.toggle()
                                } label: {
                                    Label(event.isPinned ? "Unpin" : "Pin to Overview", systemImage: event.isPinned ? "pin.slash" : "pin")
                                }
                                Button {
                                    onEditEvent(event)
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                Button(role: .destructive) {
                                    deleteEvent(event)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .navigationTitle("Countdowns")
    }

    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                filterChip(title: "All (\(events.count))", isSelected: selectedCategory == nil) {
                    selectedCategory = nil
                }
                ForEach(CountdownCategory.allCases) { category in
                    filterChip(title: category.rawValue, isSelected: selectedCategory == category) {
                        selectedCategory = (selectedCategory == category) ? nil : category
                    }
                }
            }
        }
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? Color.indigo : Color.primary.opacity(0.07))
                )
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }

    private func spotlightDetailCard(_ event: CountdownEvent) -> some View {
        let remaining = event.daysRemaining(from: metrics.referenceDate)
        let total = event.totalSpanDays()
        let elapsed = event.daysElapsed(from: metrics.referenceDate)
        let weeks = max(0, remaining) / 7
        let extraDays = max(0, remaining) % 7
        let pct = Int((event.progress(from: metrics.referenceDate) * 100).rounded())

        return BentoCard(padding: 24) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(event.category.rawValue, systemImage: event.symbolName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(event.accentColor)
                        Text(event.title)
                            .font(.title2.weight(.bold))
                        Text("Target: \(event.formattedTargetDate) · \(total)-day timeline")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    HStack(spacing: 10) {
                        Button {
                            event.isPinned.toggle()
                        } label: {
                            Label(event.isPinned ? "Pinned" : "Pin", systemImage: event.isPinned ? "pin.fill" : "pin")
                        }
                        .buttonStyle(.bordered)

                        Button("Edit") {
                            onEditEvent(event)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(event.accentColor)
                    }
                }

                HStack(spacing: 28) {
                    metricBlock(value: "\(max(0, remaining))", label: "Days Left")
                    metricBlock(value: "\(weeks)w \(extraDays)d", label: "Weeks & Days")
                    metricBlock(value: "\(elapsed) / \(total)", label: "Elapsed Span")
                    metricBlock(value: "\(pct)%", label: "Progress")
                }

                ProportionalDotGrid(
                    totalUnits: total,
                    elapsedUnits: elapsed,
                    accentColor: event.accentColor,
                    columns: 28,
                    dotSize: 9,
                    spacing: 5,
                    maxDots: 168,
                    emphasis: emphasis
                )

                if !event.notes.isEmpty {
                    Text(event.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func metricBlock(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.title2.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var emptyStateCard: some View {
        BentoCard(padding: 36) {
            VStack(spacing: 12) {
                Image(systemName: "hourglass.badge.plus")
                    .font(.largeTitle)
                    .foregroundStyle(.indigo)
                Text("No Countdowns Here Yet")
                    .font(.headline)
                Text("Create a deadline, trip, or milestone to visualize every remaining day as a dot grid.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Create Countdown", action: onCreateNew)
                    .buttonStyle(.borderedProminent)
                    .tint(.indigo)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func deleteEvent(_ event: CountdownEvent) {
        if selectedEvent?.id == event.id {
            selectedEvent = nil
        }
        modelContext.delete(event)
    }
}
