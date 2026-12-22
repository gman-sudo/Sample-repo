import SwiftData
import SwiftUI

@main
struct DayDotApp: App {
    @AppStorage("daydot.preferredColorScheme") private var colorSchemeChoice: String = "system"

    var body: some Scene {
        WindowGroup {
            RootSplitView()
                .preferredColorScheme(resolvedColorScheme)
        }
        .modelContainer(for: CountdownEvent.self)
        .commands {
            CommandGroup(after: .newItem) {
                Button("New Countdown") {
                    NotificationCenter.default.post(name: .dayDotCreateCountdown, object: nil)
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("Toggle Desk Mode") {
                    NotificationCenter.default.post(name: .dayDotToggleDeskMode, object: nil)
                }
                .keyboardShortcut("d", modifiers: [.command, .shift])
            }
        }
    }

    private var resolvedColorScheme: ColorScheme? {
        switch colorSchemeChoice {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }
}

extension Notification.Name {
    static let dayDotCreateCountdown = Notification.Name("dayDot.createCountdown")
    static let dayDotToggleDeskMode = Notification.Name("dayDot.toggleDeskMode")
}
