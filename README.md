# Histaclock

A leftovers clock, quick check-ins, cautious "hunches" and a foods-back list. iOS 17+, SwiftUI, no server,
no analytics, no third-party dependencies.

Histaclock estimates how much a dish has aged. It does not measure histamine, and it is not medical advice.

## What's in it

- A clock per dish with fridge, freezer and left-out time, and food-safety limits that override the estimate.
- One identity: the freshness ring, which is the logo, the app icon and every dish's status. Deep teal on warm paper, SF Rounded.
- A short introduction. The not-medical-advice step cannot be skipped.
- Optional local reminders (what to eat first, evening check-in), planned 14 days ahead and rebuilt whenever
  data changes or the app is opened. The check-in reminder never names food.
- Editing a dish's name and times, history, undo after Ate or Tossed, your own check-in factors.
- JSON and CSV export, import, delete all data.
- Light and dark mode, Dynamic Type, VoiceOver labels, Reduce Motion. State is always shown in words and
  symbols as well as colour.
- Siri / Shortcuts: "Batch done" and "What should I eat first".

## Run it (needs a Mac with Xcode 15 or later)

```bash
brew install xcodegen
xcodegen generate
open Histaclock.xcodeproj
```

Set your own bundle ID and signing team before running on a phone.

## Layout

- `Core/` - the rules, with no UI and no user-facing text. Tested on macOS or Linux.
- `App/` - SwiftUI screens, `Theme.swift` (design system), `Ring.swift`, string catalogs, app icon.
- `scripts/` - string catalog check and app icon source.

## Test

```bash
cd Core && swift test
python3 scripts/check_strings.py
```

## Words and translation

Every user-facing string is in `App/Localizable.xcstrings` (and Siri phrases in `App/AppShortcuts.xcstrings`),
English only for now. In code, write `String(localized: "…")`, or `LocalizedStringResource("…")` in App Intents,
and add the entry to the catalog; the check script fails otherwise. Counts have plural variations.
Saved data holds ids, not English: built-in factors are `BuiltInFactor` raw values, custom ones are
`custom:<name>`. Files saved by version 0.1 are converted on load.

The app's name is read from `INFOPLIST_KEY_CFBundleDisplayName` in `project.yml`. Export file names, the
Xcode target and `AppInfo`'s fallback still say Histaclock.

## App icon

Original artwork in `scripts/icon.svg`. Re-render with `node scripts/make_icon.js` (needs Playwright).

## Before release

- Build and try it on a device: layouts at large text sizes, dark mode, VoiceOver, notifications, Siri.
- The clock weights are placeholders with no cited source.
- Food-safety wording and the disclaimer need review for each market; translations need a native reader.

## Not built yet

Lock Screen widget, Action Button control, quiet hours, catch-up for missed evenings, an Evidence page with
sources for the clock weights, labelled tracking for the freezer test.
