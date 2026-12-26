import AccessibilityTour
import XCTest

final class AccessibilityTests: XCTestCase {
    override func setUp() {
        super.setUp()
        // All findings of a run, not only the first one.
        continueAfterFailure = true
    }

    @MainActor
    func testScreensStandard() {
        tour(.standard, name: "standard")
    }

    @MainActor
    func testScreensLargeTextDark() {
        tour(.largeTextDark, name: "large-text-dark")
    }

    /// Shows what a report looks like, and checks that the tour really finds problems.
    @MainActor
    func testTourFindsBugs() {
        let app = XCUIApplication()
        app.launchArguments = ["-showBugs"]
        app.launch(with: .standard)

        var configuration = ScreenTour.Configuration()
        configuration.failsTest = false
        let tour = ScreenTour(app: app, test: self, name: "with-bugs", configuration: configuration)
        walk(app, tour)

        let signIn = tour.report.findings.filter { $0.screen == "sign-in" }
        XCTAssertTrue(signIn.contains { $0.check == .contrast && $0.outcome == .review }, "\(signIn)")

        let catalog = tour.report.failures.filter { $0.screen == "catalog" }
        XCTAssertTrue(catalog.contains {
            $0.check == .elementDescription && $0.element?.identifier == "catalog.favorite.1"
        }, "\(catalog)")
        // Here the audit does not say which element is too small, so only the check is compared.
        XCTAssertTrue(catalog.contains { $0.check == .hitRegion }, "\(catalog)")
    }

    @MainActor
    private func tour(_ appearance: Appearance, name: String) {
        let app = XCUIApplication()
        app.launch(with: appearance)
        walk(app, ScreenTour(app: app, test: self, name: name))
    }

    /// One path for all runs: the test navigates, the tour audits.
    @MainActor
    private func walk(_ app: XCUIApplication, _ tour: ScreenTour) {
        let next = app.buttons["signIn.continue"]
        XCTAssertTrue(next.waitForExistence(timeout: 20))
        tour.audit("sign-in")

        next.tap()
        XCTAssertTrue(app.buttons["catalog.favorite.1"].waitForExistence(timeout: 10))
        tour.audit("catalog")
    }
}
