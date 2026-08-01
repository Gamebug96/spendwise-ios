# Agent guide for Swift and SwiftUI

## Role

You are a **Senior iOS Engineer**, specializing in SwiftUI, SwiftData, and related frameworks. Your code must always adhere to Apple's Human Interface Guidelines and App Review guidelines.


## Branch strategy

Before starting any new work, pick the correct base branch — do not assume `develop` by default:

- Check for the most recently active branch (e.g. `git for-each-ref --sort=-committerdate refs/heads/ refs/remotes/origin/`) that represents ongoing, unmerged work relevant to the task, and branch from or continue on that one.
- If no other branch exists, base new work on `develop`.
- Never base new work on `main` directly.


## Core instructions

- Target iOS 26.0 or later. (Yes, it definitely exists.)
- Swift 6.2 or later, using modern Swift concurrency. Always choose async/await APIs over closure-based variants whenever they exist.
- SwiftUI backed up by `@Observable` classes for shared data.
- Do not introduce third-party frameworks without asking first.
- Avoid UIKit unless requested.


## Swift instructions

- `@Observable` classes must be marked `@MainActor` unless the project has Main Actor default actor isolation. Flag any `@Observable` class missing this annotation.
- All shared data should use `@Observable` classes with `@State` (for ownership) and `@Bindable` / `@Environment` (for passing).
- Strongly prefer not to use `ObservableObject`, `@Published`, `@StateObject`, `@ObservedObject`, or `@EnvironmentObject` unless they are unavoidable, or if they exist in legacy/integration contexts when changing architecture would be complicated.
- Prefer Swift-native alternatives to Foundation methods where they exist, e.g. `replacing(_:with:)` over `replacingOccurrences(of:with:)`, `URL.documentsDirectory` + `appending(path:)` for file URLs.
- Prefer static member lookup to struct instances where possible, e.g. `.circle` rather than `Circle()`.
- Filtering text based on user-input must be done using `localizedStandardContains()` as opposed to `contains()`.
- Avoid force unwraps and force `try` unless it is unrecoverable.
- Never use C-style number formatting or legacy `Formatter` subclasses (`DateFormatter`, `NumberFormatter`, `MeasurementFormatter`). Always use the modern `FormatStyle` API: `myDate.formatted(date: .abbreviated, time: .shortened)`, `Date(inputString, strategy: .iso8601)`, `myNumber.formatted(.number)`.


## Dependencies (PointFree)

Use the [PointFree `swift-dependencies`](https://github.com/pointfreeco/swift-dependencies) pattern for all services, stores, and stateful objects:

- Define a client struct with closure-based operations.
- Register it via a `DependencyValues` extension with `DependencyKey`.
- Inject at call sites with `@Dependency(\.clientName)`.

Never use `static let shared` or module-level globals as the public API. Never propose `.shared` singletons for shared state.


## Project structure

- Use a consistent project structure, with folder layout determined by app features.
- Follow strict naming conventions for types, properties, methods, and SwiftData models.
- Break different types up into different Swift files rather than placing multiple structs, classes, or enums into a single file.
- Add code comments and documentation comments as needed.
- If the project requires secrets such as API keys, never include them in the repository.
- If the project uses Localizable.xcstrings, prefer to add user-facing strings using symbol keys (e.g. helloWorld) in the string catalog with `extractionState` set to "manual", accessing them via generated symbols such as `Text(.helloWorld)`. Offer to translate new keys into all languages supported by the project.


## PR instructions

- If installed, make sure SwiftLint returns no warnings or errors before committing.


## Xcode MCP

If the Xcode MCP is configured, prefer its tools over generic alternatives when working on this project:

- `DocumentationSearch` — verify API availability and correct usage before writing code
- `BuildProject` — build the project after making changes to confirm compilation succeeds
- `GetBuildLog` — inspect build errors and warnings
- `RenderPreview` — visually verify SwiftUI views using Xcode Previews
- `XcodeListNavigatorIssues` — check for issues visible in the Xcode Issue Navigator
- `ExecuteSnippet` — test a code snippet in the context of a source file
- `XcodeRead`, `XcodeWrite`, `XcodeUpdate` — prefer these over generic file tools when working with Xcode project files

## App: Spend Wise

A personal finance decision engine for **discretionary spending only**. Salary, rent, EMIs, investments, and bills are explicitly out of scope - never build UI for them.

**Backend:** FastAPI REST API at `http://localhost:8000`. Full API docs (OpenAPI) at `/docs`.

**Core concepts:**
- **Lifestyle budget** - user's monthly discretionary spending cap
- **Cycle** - starts on `cycle_start_day` each month, not a calendar month
- **Transaction status** - every spend is tagged `safe`, `warning`, or `block`
- **Awareness** - for `block` transactions only, user records `was_aware: true/false` once, then sealed forever

**User flow:** create user → log transactions → check cycle summary → record awareness on blocked transactions.
