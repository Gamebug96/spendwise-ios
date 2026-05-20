---
description: Scaffold a new dependency client following the Pointfree-inspired DI pattern
user-invocable: true
---

# Create New Dependency Client

Create a new dependency client for: $ARGUMENTS

## Steps

1. **Create the client struct** in `TrekMobile/Services/Dependencies/`:
   - Define a struct with closure-based properties for each operation
   - Add a `static func live() -> Self` factory with real implementations
   - Closures enable easy mocking — each operation is independently replaceable

2. **Register in DependencyValues** (`TrekMobile/Services/Dependencies/DI/DependencyValues.swift`):
   - Add a property for the new client
   - Wire it in the `.live` static instance
   - Wire a mock version in the `.mock` static instance

3. **Usage pattern**:
   - In SwiftUI views or lightweight contexts: `@Dependency(\.clientName) var clientName`
   - In ViewModels and services: prefer initializer-based injection

## Template

```swift
// {ClientName}.swift
import Foundation

struct {ClientName} {
    var someOperation: @Sendable (Input) async throws -> Output
    // Add more operations as needed
}

extension {ClientName} {
    static func live() -> Self {
        Self(
            someOperation: { input in
                // Real implementation
            }
        )
    }
}
```

Then in `DependencyValues.swift`, add:
```swift
var clientName: {ClientName}
```

And wire in both `.live` and `.mock`.
