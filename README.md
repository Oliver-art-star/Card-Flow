# CardFlow

A spaced repetition flashcard app for iOS built with SwiftUI and Core Data.

## Features

- **Deck Management** — Create and organize flashcard decks with custom colors and language pairs
- **Flip Study Mode** — Classic card-flip review with SM-2 spaced repetition scheduling
- **Mixed Testing** — Multiple-choice and type-in quizzes with configurable question count
- **Sprint Challenge** — 60-second speed round to test recall under pressure
- **Text-to-Speech** — Built-in TTS for 18 languages to practice pronunciation
- **Analytics Dashboard** — Track accuracy, hardest words, and 7-day review forecast
- **Achievements** — Unlock milestones based on reviews, streaks, and progress
- **Bulk Import** — Paste word lists in `word;translation` format for quick deck creation
- **Image Support** — Attach images to card fronts and backs
- **Light & Dark Theme** — System-adaptive UI with manual theme override in settings

## Tech Stack

- **UI**: SwiftUI
- **Persistence**: Core Data (programmatic model, no .xcdatamodeld)
- **Algorithm**: SM-2 (SuperMemo 2) spaced repetition
- **Audio**: AVSpeechSynthesizer for text-to-speech
- **Architecture**: MVVM-lite with `@FetchRequest` and `@ObservedObject`

## Requirements

- iOS 17.0+
- Xcode 16.0+

## Getting Started

1. Clone the repository
2. Open `AnkiFlow.xcodeproj` in Xcode
3. Build and run on a simulator or device

## Project Structure

```
CardFlow/
├── CardFlowApp.swift          # App entry point
├── Models/
│   └── CoreDataModel.swift    # Core Data entities and schema
├── Services/
│   ├── Achievements.swift     # Achievement definitions and criteria
│   ├── Haptics.swift          # Haptic feedback utilities
│   ├── LanguageService.swift  # TTS and language configuration
│   ├── PersistenceController.swift  # Core Data stack
│   └── SM2Engine.swift        # SM-2 algorithm implementation
└── Views/
    ├── ContentView.swift      # Tab bar navigation
    ├── DeckListView.swift     # Deck grid with stats
    ├── DeckDetailView.swift   # Card list and actions
    ├── CreateDeckView.swift   # New deck form
    ├── CardEditorViews.swift  # Add/edit/import cards
    ├── AnalyticsViews.swift   # Stats, achievements, settings
    ├── Study/
    │   └── FlipStudyView.swift  # Flip card study mode
    └── Test/
        ├── TestView.swift     # Quiz and typing test
        └── SprintView.swift   # Timed speed challenge
```

## License

This project is for personal/educational use.
