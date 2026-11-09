# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

SpeakLink is a SwiftUI iOS/iPadOS app (deployment target iOS 18, device family iPhone + iPad) that speaks phrases aloud via `AVSpeechSynthesizer` for people who can't talk. It has no third-party dependencies: only SwiftUI, StoreKit 2, TipKit, PencilKit and AVKit.

## Build

There is one Xcode project, one app target and one shared scheme. The scheme is named **`VoiceLink`** (a legacy name) and builds `SpeakLink.app`.

```sh
xcodebuild -project SpeakLink.xcodeproj -scheme VoiceLink \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

- There are no test targets.
- There is no linter or formatter configuration.
- The Run action uses `SpeakLink/StoreConfiguration.storekit` for local in-app purchase testing. Product IDs in that file must match `SubscriptionTier` raw values in `Utilities/Store.swift`.

## Architecture

- **App entry** (`SpeakLinkApp.swift`): shows `IntroScreen` until `hasSeenIntro` is set, then `TabsContainerView`. Finishing `IntroScreen` sets `hasSeenIntro` and the one-time `showOnboardingPaywall` flag; `TabsContainerView` clears the flag, refreshes entitlements, and shows `SubscriptionScreen` over the tabs to non-subscribers. That paywall must stay closable (X and "Continue with free version"). A single `Store` is created here and injected with `.environmentObject`. Screens read it with `@EnvironmentObject var store: Store`. The app also refreshes entitlements when the scene becomes active and configures TipKit there.
- **Tabs** (`TabsContainerView.swift`): Quick Speak (`PhrasesScreen`), Type (`CustomPhraseEntryScreen`), Draw (`DrawingScreen`), Settings (`SettingsScreen`). It also triggers `ReviewManager.requestReview()`.
- **Phrases**: `Phrase` (`Utilities/Phrases.swift`) is one large enum. Each case maps to `category`, `displayText` and `textToSpeak` through separate `switch` statements. `PhraseCategory` lists which phrases appear in each category and sets each category's card color. To add a phrase, update the `Phrase` cases, all three switches, and the matching `PhraseCategory.phrases` list.
  - Favorites are saved as `Phrase` raw values (the case names) in `Extensions/UserDefaults+Ext.swift`, so **renaming a `Phrase` case drops it from users' favorites**. Older versions saved indices into `Phrase.allCases`, and `loadFavoritePhrases()` converts those once on first load.
- **Speech**: each screen owns its own `AVSpeechSynthesizer`. The speech rate comes from `@AppStorage(AppStorageKeys.speechSpeed)`. `SpeechDelegate` is a small callback wrapper for knowing when speaking finishes.
- **Monetization** (`Utilities/Store.swift`): StoreKit 2 with monthly and yearly subscriptions plus a lifetime non-consumable purchase. `isFeatureLocked(_ PremiumFeature)` is the single gate for paid features:
  - **Custom phrases**: free users get `Constants.amountOfFreePhrases` per day. The daily counter lives in `UserDefaults` (`customPhrasesUsedToday` / `lastCustomPhraseDate`). `Store` resets it, and `CustomPhraseEntryScreen` increments it.
  - **Drawing tools and favorites**: subscribers only. `DrawingScreen` also tracks `userDrawingCount`, compared against `Constants.amountOfFreeDrawings`.
  - Locked features show the upsell with the `.premiumFeatureOverlay(for:isPresented:)` view modifier (`Extensions/View+Ext.swift`, which wraps `Views/SubscriptionOverlay.swift`). The full paywall is `SubscriptionScreen`.
- **Persistence**: there is no database. All state is in `UserDefaults`/`@AppStorage`, and every key is defined in `Utilities/AppStorageKeys.swift`. Add new keys there.
- **Appearance**: `ColorSchemeModifier` applies the user's Light/Dark/System choice (`AppAppearance`) at the root. The accent tint is `Theme.accent` (a muted sage green in `Extensions/View+Ext.swift`). Colors are kept calm on purpose: use them for meaning, not decoration.
