# Histaclock

A leftovers clock, quick check-ins, cautious "hunches" and a foods-back list. iOS 17+, SwiftUI, no server.

Histaclock estimates how much a dish has aged. It does not measure histamine, and it is not medical advice.

## Run it (needs a Mac with Xcode)

```bash
brew install xcodegen
xcodegen generate
open Histaclock.xcodeproj
```

Set your own bundle ID and signing team before running on a phone.

## Test the rules

```bash
cd Core && swift test
```

## Not built yet

Lock Screen widget, Action Button control, check-in reminders and quiet hours, custom check-in factors,
editing a dish's times, catch-up for missed evenings, an Evidence page with sources for the clock weights,
and labelled tracking for the freezer test.
