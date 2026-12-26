# AccessibilityTour

[![CI](https://github.com/Gomarov/AccessibilityTour/actions/workflows/ci.yml/badge.svg)](https://github.com/Gomarov/AccessibilityTour/actions/workflows/ci.yml)
[![Compatible Swift versions](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2FGomarov%2FAccessibilityTour%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/Gomarov/AccessibilityTour)
[![iOS 17 or later](https://img.shields.io/badge/iOS-17%2B-blue)](https://swiftpackageindex.com/Gomarov/AccessibilityTour)

Walk through the screens of your iOS app in a UI test, run Apple's accessibility audit on each one, and get one readable report.

```swift
import AccessibilityTour
import XCTest

final class AccessibilityTests: XCTestCase {
    @MainActor
    func testCheckout() {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launch(with: .largeTextDark)
        let tour = ScreenTour(app: app, test: self, name: "large-text-dark")

        tour.audit("sign-in")
        app.buttons["signIn.continue"].tap()
        tour.audit("catalog")
    }
}
```

A part of a real report, from the [example app](Example):

> **2 screens · 7 to fix · 2 to review · 0 ignored**
>
> | Screen | Issue | Element | Related criteria |
> |---|---|---|---|
> | sign-in | Element has no description | [signIn.code] | WCAG 1.1.1, WCAG 4.1.2 |
> | catalog | Hit area is too small | not named by the audit | WCAG 2.5.8 |

## Why not only `performAccessibilityAudit`?

Apple's audit is good, and this package is a thin layer on top of it. The layer solves what I met when I used the audit on every screen of an app:

| Problem | What the package does |
|---|---|
| The audit stops being useful when it cries wolf. On iOS 26 it measures text under blurred bars and reports low contrast. | Rules for these cases. A rule never hides a finding: it stays in the report with the reason. |
| Contrast and cut text are not stable enough to block a pull request, but they are worth a look. | Three outcomes: **to fix** fails the test, **to review** does not, **ignored** has a reason. |
| Results are spread over test logs. | One Markdown and one JSON file for each tour, plus a screenshot of each screen in the test result. |
| "Trait issue" does not say why it matters. | Each finding has the related WCAG 2.2 criteria and EN 301 549 clauses. |
| Large text and dark mode need their own runs. | `app.launch(with: .largeTextDark)`. The app needs no code for it. |

## Install

Xcode 16 or later, iOS 17 or later. In Xcode: **File > Add Package Dependencies**, then paste:

```
https://github.com/Gomarov/AccessibilityTour
```

Add the library to your **UI test target**, not to the app.

## Use

### Start without failing the build

The first run in an old project can show dozens of findings. Collect them first:

```swift
var configuration = ScreenTour.Configuration()
configuration.failsTest = false
```

Then fix the important ones, accept the rest one by one, and turn failing on:

```swift
configuration.ignoreRules.append(
    .knownIssue(screen: "cart", identifier: "cart.promo", check: .hitRegion, reason: "APP-123, planned for 2.4")
)
```

### Tell the tour what covers the content

The audit measures pixels. If a pinned button covers half a row, the contrast of that row looks wrong. Name such controls:

```swift
configuration.pinnedControls = ["checkout.pay"]
configuration.floatingControls = ["list.add"]
```

### Write your own rule

```swift
configuration.ignoreRules.append(
    IgnoreRule(reason: "chart labels, checked by hand", checks: [.contrast]) {
        $0.element.identifier.hasPrefix("chart.")
    }
)
```

### Get the report in CI

Give the tests a folder. `xcodebuild` passes variables with the prefix `TEST_RUNNER_` to them:

```bash
TEST_RUNNER_ACCESSIBILITY_TOUR_REPORTS="$PWD/reports" \
xcodebuild test -scheme MyApp -destination 'platform=iOS Simulator,name=iPhone 17'

cat reports/*.md >> "$GITHUB_STEP_SUMMARY"
```

This works in the simulator, because there the tests can write to the disk of the Mac. [ci.yml](.github/workflows/ci.yml) of this repository is a complete example.

## Good to know

- **No findings does not mean accessible.** The audit cannot tell that a label is wrong, that the reading order is confusing or that an error is never spoken. Test with VoiceOver and with large text as well. My [EAA mobile kit](https://github.com/Gomarov/eaa-mobile-kit) has a checklist for that.
  A real case from the example app: the audit found nothing on a field whose only label was a pale placeholder.
- **Criteria are a hint, not a verdict.** Apple does not test against WCAG, and its thresholds can differ. For example, "Hit area is too small" can be fine under WCAG 2.5.8.
- **The dynamic type check is off by default.** It reports layouts that rearrange themselves for large text. Run the tour with `.largeTextDark` instead. To turn it on, set `configuration.auditTypes = .all`.
- **Sometimes the audit does not name the element.** This happens often for touch areas in SwiftUI. Compare the finding with the screenshot.
- **The audit can time out on a slow CI machine.** The tour repeats it once; change this with `configuration.timeoutRetries`. If it still does not finish, the test fails and the report lists the screen under "Audit not finished".
- **The color scheme stays.** `launch(with:)` changes it for the whole simulator.
- **Rules can be wrong too.** Read the "Ignored" part of the report from time to time.

## Example

[Example/Shop.xcodeproj](Example) is a small app with two versions of each screen: with accessibility bugs and fixed. Its tests check that the fixed screens pass and that the tour finds the bugs. Read [SignInView.swift](Example/Shop/SignInView.swift) and [CatalogView.swift](Example/Shop/CatalogView.swift) side by side with the report.

## Status

Version 0.1. It grew out of the tests of my own app. The API can change before 1.0. Issues and examples of false reports are welcome.

[MIT](LICENSE) © 2026 Pavel Gomarov
