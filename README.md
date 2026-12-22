# DayDot — Minimalist Visual Countdown & Calendar for iPadOS

**DayDot** is a native iPadOS SwiftUI app that visualizes how many days remain in the year, quarter, month, week, and your personal countdowns using minimalist dot matrices and bento cards.

## Features

- **Overview Bento Dashboard**: Live "days left in year" hero card with an interactive 365/366-day dot matrix, period progress bento cards (Month, Quarter, Week, and 24-hour Today), and pinned custom countdowns.
- **Year Matrix View**: Full-canvas visual representation of the entire year in three layouts — **365 Stream**, **12-Month Bento**, and **52-Week Columns** — with customizable dot shapes (*Dots*, *Squares*, *Ticks*) and emphasis modes (*Remaining Lit* vs. *Elapsed Filled*).
- **Custom Countdowns (SwiftData)**: Track trips, launches, exams, and personal milestones with proportional dot grids, category filters, spotlight metrics (weeks/days/elapsed span), pinning, and context menus.
- **Interactive Month Calendar**: Monthly calendar tiles with relative day offsets (`+12d`), event dot indicators, and one-tap countdown creation from any future date.
- **Desk Mode (`Shift + Cmd + D`)**: Distraction-free full-screen OLED display designed for an iPad on a desk stand, with a live clock and quick switcher across the year and custom countdowns.
- **WidgetKit Ready**: Includes drop-in Small and Medium Home Screen widget views in `Sources/Widgets/DayDotWidgetViews.swift`.

## Project Structure

```text
DayDot.swiftpm/
├── Package.swift
└── Sources/
    ├── App/
    │   └── DayDotApp.swift
    ├── Models/
    │   ├── CalendarMetrics.swift
    │   └── CountdownEvent.swift
    ├── Theme/
    │   └── DayDotTheme.swift
    ├── Views/
    │   ├── Components/
    │   │   ├── BentoCard.swift
    │   │   └── DotMatrixView.swift
    │   ├── AddEditCountdownSheet.swift
    │   ├── CountdownsView.swift
    │   ├── DeskModeView.swift
    │   ├── MonthCalendarView.swift
    │   ├── OverviewBentoView.swift
    │   ├── RootSplitView.swift
    │   └── YearMatrixView.swift
    └── Widgets/
        └── DayDotWidgetViews.swift
```

## How to Run

### Option 1: Xcode (macOS)
1. Open `DayDot.swiftpm` directly in **Xcode 15 or later** (`File -> Open -> DayDot.swiftpm`).
2. Select an **iPad** simulator (e.g., *iPad Pro 13-inch (M4)*) or your connected iPad.
3. Press **Cmd + R** to build and run.

### Option 2: Swift Playgrounds (Directly on iPad)
1. Copy the `DayDot.swiftpm` folder to iCloud Drive or AirDrop it to your iPad.
2. Open it in **Swift Playgrounds 4.4+** on iPadOS 17+ and tap **Run**.

## Keyboard Shortcuts (iPad External Keyboard)

- `Cmd + N`: Create a new countdown
- `Shift + Cmd + D`: Toggle full-screen Desk Mode
