import SwiftData
import SwiftUI

/// Primary navigation sections tailored for iPadOS `NavigationSplitView`.
enum DayDotSection: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case yearMatrix = "Year Matrix"
    case countdowns = "Countdowns"
    case monthCalendar = "Calendar"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .yearMatrix: return "circle.grid.3x3.fill"
        case .countdowns: return "hourglass"
        case .monthCalendar: return "calendar"
        }
    }
}

struct RootSplitView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query(sort: \CountdownEvent.targetDate) private var events: [CountdownEvent]

    @AppStorage("daydot.hasSeededSamples") private var hasSeededSamples = false
    @AppStorage("daydot.dotShape") private var dotShapeRaw = DotShapeStyle.circle.rawValue
    @AppStorage("daydot.dotEmphasis") private var dotEmphasisRaw = DotEmphasisMode.remainingLit.rawValue
    @AppStorage("daydot.preferredColorScheme") private var colorSchemeChoice = "system"

    @State private var selectedSection: DayDotSection? = .overview
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var showingAddSheet = false
    @State private var editingEvent: CountdownEvent?
    @State private var presetTargetDate: Date?
    @State private var showingDeskMode = false

    private var dotShape: DotShapeStyle {
        DotShapeStyle(rawValue: dotShapeRaw) ?? .circle
    }

    private var dotEmphasis: DotEmphasisMode {
        DotEmphasisMode(rawValue: dotEmphasisRaw) ?? .remainingLit
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let metrics = CalendarMetrics(referenceDate: context.date)

            NavigationSplitView(columnVisibility: $columnVisibility) {
                sidebar(metrics: metrics)
            } detail: {
                detailContent(metrics: metrics)
                    .background(DayDotTheme.canvasBackground(for: colorScheme).ignoresSafeArea())
                    .toolbar {
                        ToolbarItemGroup(placement: .topBarTrailing) {
                            Button {
                                showingDeskMode = true
                            } label: {
                                Label("Desk Mode", systemImage: "ipad.landscape")
                            }
                            .help("Full-screen desk display (Shift+Cmd+D)")

                            Button {
                                presetTargetDate = nil
                                editingEvent = nil
                                showingAddSheet = true
                            } label: {
                                Label("New Countdown", systemImage: "plus")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.indigo)
                        }
                    }
            }
            .navigationSplitViewStyle(.balanced)
            .fullScreenCover(isPresented: $showingDeskMode) {
                DeskModeView(
                    metrics: metrics,
                    events: events,
                    dotShape: dotShape,
                    emphasis: dotEmphasis
                )
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddEditCountdownSheet(
                eventToEdit: editingEvent,
                initialTargetDate: presetTargetDate
            )
        }
        .onAppear {
            seedInitialDataIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: .dayDotCreateCountdown)) { _ in
            presetTargetDate = nil
            editingEvent = nil
            showingAddSheet = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .dayDotToggleDeskMode)) { _ in
            showingDeskMode.toggle()
        }
    }

    @ViewBuilder
    private func sidebar(metrics: CalendarMetrics) -> some View {
        List(selection: $selectedSection) {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "circle.grid.2x2.fill")
                            .foregroundStyle(.indigo)
                        Text("DayDot")
                            .font(.headline.weight(.bold))
                        Spacer()
                        Text("\(metrics.year)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(metrics.daysRemainingInYear)")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text("days left")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    ProgressView(value: metrics.yearProgress.fractionElapsed)
                        .tint(.indigo)

                    Text("\(metrics.yearProgress.percentElapsed)% of \(metrics.year) complete")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section("Views") {
                ForEach(DayDotSection.allCases) { section in
                    NavigationLink(value: section) {
                        Label(section.rawValue, systemImage: section.symbolName)
                    }
                }
            }

            Section("Display Style") {
                Picker("Dots", selection: $dotShapeRaw) {
                    ForEach(DotShapeStyle.allCases) { style in
                        Text(style.rawValue).tag(style.rawValue)
                    }
                }

                Picker("Emphasis", selection: $dotEmphasisRaw) {
                    ForEach(DotEmphasisMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode.rawValue)
                    }
                }

                Picker("Appearance", selection: $colorSchemeChoice) {
                    Text("System").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
            }
        }
        .navigationTitle("DayDot")
    }

    @ViewBuilder
    private func detailContent(metrics: CalendarMetrics) -> some View {
        switch selectedSection ?? .overview {
        case .overview:
            OverviewBentoView(
                metrics: metrics,
                events: events,
                dotShape: dotShape,
                emphasis: dotEmphasis,
                onCreateForDate: { date in
                    presetTargetDate = date
                    editingEvent = nil
                    showingAddSheet = true
                },
                onEditEvent: { event in
                    editingEvent = event
                    presetTargetDate = nil
                    showingAddSheet = true
                },
                onOpenYearMatrix: {
                    selectedSection = .yearMatrix
                }
            )
        case .yearMatrix:
            YearMatrixView(
                metrics: metrics,
                events: events,
                dotShape: $dotShapeRaw,
                emphasis: $dotEmphasisRaw,
                onCreateForDate: { date in
                    presetTargetDate = date
                    editingEvent = nil
                    showingAddSheet = true
                }
            )
        case .countdowns:
            CountdownsView(
                metrics: metrics,
                events: events,
                emphasis: dotEmphasis,
                onCreateNew: {
                    presetTargetDate = nil
                    editingEvent = nil
                    showingAddSheet = true
                },
                onEditEvent: { event in
                    editingEvent = event
                    presetTargetDate = nil
                    showingAddSheet = true
                }
            )
        case .monthCalendar:
            MonthCalendarView(
                metrics: metrics,
                events: events,
                onCreateForDate: { date in
                    presetTargetDate = date
                    editingEvent = nil
                    showingAddSheet = true
                }
            )
        }
    }

    private func seedInitialDataIfNeeded() {
        guard !hasSeededSamples else { return }
        if events.isEmpty {
            for sample in CountdownEvent.seedSamples() {
                modelContext.insert(sample)
            }
        }
        hasSeededSamples = true
    }
}
