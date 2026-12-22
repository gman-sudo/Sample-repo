import SwiftData
import SwiftUI

struct AddEditCountdownSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let eventToEdit: CountdownEvent?
    let initialTargetDate: Date?

    @State private var title: String = ""
    @State private var targetDate: Date = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    @State private var startDate: Date = Calendar.current.startOfDay(for: Date())
    @State private var category: CountdownCategory = .milestone
    @State private var accentHex: String = "#6366F1"
    @State private var symbolName: String = "flag.checkered"
    @State private var notes: String = ""
    @State private var isPinned: Bool = true
    @State private var visualStyle: CountdownVisualStyle = .dotGrid

    private var isEditing: Bool { eventToEdit != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Countdown Details") {
                    TextField("Title (e.g., Product Launch, Japan Trip)", text: $title)

                    DatePicker("Target Date", selection: $targetDate, displayedComponents: .date)
                    DatePicker("Start Date (for progress grid)", selection: $startDate, displayedComponents: .date)

                    Picker("Category", selection: $category) {
                        ForEach(CountdownCategory.allCases) { cat in
                            Label(cat.rawValue, systemImage: cat.defaultSymbol).tag(cat)
                        }
                    }

                    Toggle("Pin to Overview Dashboard", isOn: $isPinned)
                }

                Section("Appearance") {
                    Picker("Card Visual Style", selection: $visualStyle) {
                        ForEach(CountdownVisualStyle.allCases) { style in
                            Label(style.rawValue, systemImage: style.symbolName).tag(style)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Accent Color")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        HStack(spacing: 12) {
                            ForEach(DayDotTheme.paletteHexes, id: \.hex) { swatch in
                                let color = Color(hex: swatch.hex) ?? .indigo
                                Circle()
                                    .fill(color)
                                    .frame(width: 28, height: 28)
                                    .overlay {
                                        if accentHex.lowercased() == swatch.hex.lowercased() {
                                            Circle()
                                                .strokeBorder(.primary, lineWidth: 2.5)
                                                .scaleEffect(1.22)
                                        }
                                    }
                                    .onTapGesture {
                                        accentHex = swatch.hex
                                    }
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Icon")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 10) {
                            ForEach(DayDotTheme.symbolChoices, id: \.self) { symbol in
                                Button {
                                    symbolName = symbol
                                } label: {
                                    Image(systemName: symbol)
                                        .font(.body)
                                        .frame(width: 36, height: 36)
                                        .background(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .fill(symbolName == symbol ? (Color(hex: accentHex) ?? .indigo).opacity(0.2) : Color.primary.opacity(0.05))
                                        )
                                        .foregroundStyle(symbolName == symbol ? (Color(hex: accentHex) ?? .indigo) : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Section("Notes") {
                    TextField("Optional milestone reminders or notes...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                if let eventToEdit {
                    Section {
                        Button(role: .destructive) {
                            modelContext.delete(eventToEdit)
                            dismiss()
                        } label: {
                            Label("Delete Countdown", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Countdown" : "New Countdown")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isEditing ? "Save" : "Create") {
                        save()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear(perform: loadInitialValues)
        }
    }

    private func loadInitialValues() {
        if let event = eventToEdit {
            title = event.title
            targetDate = event.targetDate
            startDate = event.startDate
            category = event.category
            accentHex = event.accentHex
            symbolName = event.symbolName
            notes = event.notes
            isPinned = event.isPinned
            visualStyle = event.visualStyle
        } else if let preset = initialTargetDate {
            targetDate = preset
            startDate = Calendar.current.startOfDay(for: Date())
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let safeStart = min(startDate, targetDate)

        if let event = eventToEdit {
            event.title = trimmed
            event.targetDate = targetDate
            event.startDate = safeStart
            event.category = category
            event.accentHex = accentHex
            event.symbolName = symbolName
            event.notes = notes
            event.isPinned = isPinned
            event.visualStyle = visualStyle
        } else {
            let newEvent = CountdownEvent(
                title: trimmed,
                targetDate: targetDate,
                startDate: safeStart,
                category: category,
                accentHex: accentHex,
                symbolName: symbolName,
                notes: notes,
                isPinned: isPinned,
                visualStyle: visualStyle
            )
            modelContext.insert(newEvent)
        }
        dismiss()
    }
}
