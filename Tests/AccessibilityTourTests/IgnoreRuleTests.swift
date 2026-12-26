import CoreGraphics
import XCTest
@testable import AccessibilityTour

final class IgnoreRuleTests: XCTestCase {
    private let window = CGRect(x: 0, y: 0, width: 400, height: 800)

    func testStandardRulesKeepAFindingInTheMiddleOfTheScreen() {
        XCTAssertNil(reason(for: element(y: 300)))
    }

    func testStandardRulesApplyToContrastOnly() {
        let disabled = element(y: 300, isEnabled: false)
        XCTAssertEqual(reason(for: disabled), "disabled control")
        for check in AuditCheck.allCases where check != .contrast {
            XCTAssertNil(reason(for: disabled, check: check), "\(check)")
        }
    }

    func testElementOutsideTheWindow() {
        XCTAssertEqual(reason(for: element(y: 790)), "not fully on screen")
    }

    func testContentUnderTheTabBarIsIgnoredButTabsAreNot() {
        let layout = ScreenLayout(window: window, tabBarTop: 720, tabLabels: ["Home"])
        XCTAssertEqual(reason(for: element(y: 700), layout: layout), "under the tab bar edge effect")
        XCTAssertNil(reason(for: element(label: "Home", y: 730, isButton: true), layout: layout))
        // Text with the same label as a tab is still content.
        XCTAssertNotNil(reason(for: element(label: "Home", y: 730), layout: layout))
    }

    func testContentUnderTheNavigationBarIsIgnoredButItsTitleIsNot() {
        let layout = ScreenLayout(window: window, navigationBar: CGRect(x: 0, y: 60, width: 400, height: 50))
        XCTAssertEqual(reason(for: element(y: 105), layout: layout), "under the top edge effect")
        XCTAssertNil(reason(for: element(y: 70), layout: layout))
        XCTAssertNil(reason(for: element(y: 160), layout: layout))
    }

    func testRowUnderAPinnedButtonIsIgnoredButThePanelIsNot() {
        let layout = ScreenLayout(window: window, pinnedControls: ["pay": CGRect(x: 0, y: 600, width: 400, height: 50)])
        XCTAssertEqual(reason(for: element(y: 590), layout: layout), "partly under a pinned control")
        XCTAssertNil(reason(for: element(identifier: "pay", y: 600, isButton: true), layout: layout))
        // A second button of the same panel, below the pinned one.
        XCTAssertNil(reason(for: element(identifier: "later", y: 660, isButton: true), layout: layout))
    }

    func testFloatingButtonCoversOnlyWhatItTouches() {
        let layout = ScreenLayout(window: window, floatingControls: ["add": CGRect(x: 300, y: 500, width: 60, height: 60)])
        XCTAssertEqual(reason(for: element(y: 510), layout: layout), "partly under a floating control")
        XCTAssertNil(reason(for: element(y: 400), layout: layout))
        XCTAssertNil(reason(for: element(identifier: "add", y: 500, isButton: true), layout: layout))
    }

    func testKnownIssueMatchesOneElementOnOneScreen() {
        let rule = IgnoreRule.knownIssue(screen: "cart", identifier: "promo", check: .hitRegion, reason: "APP-12")
        func matches(screen: String, identifier: String, check: AuditCheck) -> Bool {
            rule.matches(.init(screen: screen, check: check, element: element(identifier: identifier, y: 300), layout: .init(window: window)))
        }
        XCTAssertTrue(matches(screen: "cart", identifier: "promo", check: .hitRegion))
        XCTAssertFalse(matches(screen: "home", identifier: "promo", check: .hitRegion))
        XCTAssertFalse(matches(screen: "cart", identifier: "pay", check: .hitRegion))
        XCTAssertFalse(matches(screen: "cart", identifier: "promo", check: .contrast))
    }

    // MARK: - Helpers

    private func element(
        identifier: String = "", label: String = "Text", y: CGFloat, isButton: Bool = false, isEnabled: Bool = true
    ) -> ElementSnapshot {
        ElementSnapshot(
            identifier: identifier, label: label, isButton: isButton, isEnabled: isEnabled,
            frame: CGRect(x: 20, y: y, width: 360, height: 30)
        )
    }

    private func reason(for element: ElementSnapshot, check: AuditCheck = .contrast, layout: ScreenLayout? = nil) -> String? {
        let candidate = IgnoreRule.Candidate(
            screen: "screen", check: check, element: element, layout: layout ?? ScreenLayout(window: window)
        )
        return IgnoreRule.standard.first { $0.matches(candidate) }?.reason
    }
}
