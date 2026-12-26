#if os(iOS)
import XCTest

/// Audits the screens of an app one by one inside a UI test and writes one report about all of them.
///
/// Your test navigates, the tour audits:
///
/// ```swift
/// let app = XCUIApplication()
/// app.launch(with: .largeTextDark)
/// let tour = ScreenTour(app: app, test: self, name: "large-text-dark")
/// tour.audit("sign-in")
/// app.buttons["signIn.submit"].tap()
/// tour.audit("catalog")
/// ```
@MainActor
public final class ScreenTour {
    public struct Configuration: Sendable {
        /// Checks to run.
        ///
        /// `.dynamicType` is off: it compares the screen before and after a change of the text size, so it
        /// reports layouts that rearrange themselves for large text. Run the tour with
        /// ``Appearance/largeTextDark`` instead: there `.textClipped` and the screenshots show real problems.
        public var auditTypes: XCUIAccessibilityAuditType = .all.subtracting(.dynamicType)

        /// Checks that go to the review list and do not fail the test. On iOS 26 these two are not stable
        /// enough to block a pull request.
        public var reviewChecks: Set<AuditCheck> = [.contrast, .textClipped]

        public var ignoreRules: [IgnoreRule] = IgnoreRule.standard

        /// Identifiers of controls that are pinned to the bottom above scrolling content.
        public var pinnedControls: [String] = []

        /// Identifiers of buttons that float over content.
        public var floatingControls: [String] = []

        /// Set to `false` to collect findings without failing the test, for example in the first weeks.
        public var failsTest = true

        /// Pause before each audit. In the middle of a transition the audit sees half-transparent text.
        public var settleTime: TimeInterval = 1.2

        /// How many times to repeat the audit of a screen if it timed out. Other errors are not repeated.
        /// If the last attempt times out too, the test fails and the report lists the screen as not finished.
        public var timeoutRetries = 1

        /// Attach a screenshot of each screen to the test result.
        public var attachesScreenshots = true

        /// Folder for `<name>.md` and `<name>.json`. By default it is the environment variable
        /// `ACCESSIBILITY_TOUR_REPORTS`; pass it to `xcodebuild` as `TEST_RUNNER_ACCESSIBILITY_TOUR_REPORTS`.
        /// Works in the simulator, where the test can write to the disk of the Mac.
        public var reportFolder: URL? = ProcessInfo.processInfo.environment["ACCESSIBILITY_TOUR_REPORTS"]
            .flatMap { $0.isEmpty ? nil : URL(fileURLWithPath: $0, isDirectory: true) }

        public init() {}
    }

    public private(set) var report: Report

    private let app: XCUIApplication
    private let test: XCTestCase
    private let configuration: Configuration

    /// - Parameter name: Name of the report, and of its files. Give each tour in a test run its own name.
    public init(app: XCUIApplication, test: XCTestCase, name: String, configuration: Configuration = Configuration()) {
        self.app = app
        self.test = test
        self.configuration = configuration
        report = Report(name: name)
    }

    /// Audits what is on the screen now.
    ///
    /// Set `continueAfterFailure = true` in the test case to get all findings and not only the first one.
    /// - Returns: The findings of this screen, ignored ones too.
    @discardableResult
    public func audit(_ screen: String, file: StaticString = #filePath, line: UInt = #line) -> [Finding] {
        Thread.sleep(forTimeInterval: configuration.settleTime)
        if configuration.attachesScreenshots {
            attach(XCTAttachment(screenshot: app.screenshot()), name: "\(report.name)-\(screen)")
        }

        let (findings, error) = AuditRetry.run(retries: configuration.timeoutRetries) { findings in
            var found: [Finding] = []
            defer { findings = found }
            try app.performAccessibilityAudit(for: configuration.auditTypes) { issue in
                found.append(self.finding(for: issue, screen: screen))
                // The tour reports failures itself, with the name of the screen.
                return true
            }
        }

        // Save first: a failure can stop the test.
        report.add(screen: screen, findings: findings, isFinished: error == nil)
        saveReport(file: file, line: line)
        if let error {
            // For example, it timed out. This is never a pass.
            XCTFail("\(screen): the audit did not finish: \(error)", file: file, line: line)
        }
        if configuration.failsTest {
            for finding in findings where finding.outcome == .failure {
                XCTFail(finding.message, file: file, line: line)
            }
        }
        return findings
    }

    // MARK: - Findings

    private func finding(for issue: XCUIAccessibilityAuditIssue, screen: String) -> Finding {
        let check = AuditCheck(issue.auditType)
        // Reading a property of an element that has already disappeared fails the test.
        let element = issue.element.flatMap { $0.exists ? ElementSnapshot($0) : nil }
        return Finding(
            screen: screen,
            check: check,
            summary: issue.compactDescription,
            element: element,
            outcome: outcome(check: check, element: element, screen: screen)
        )
    }

    private func outcome(check: AuditCheck, element: ElementSnapshot?, screen: String) -> Finding.Outcome {
        if let element {
            // The audit scrolls the screen, so the layout is read again for each finding.
            let candidate = IgnoreRule.Candidate(screen: screen, check: check, element: element, layout: currentLayout())
            if let rule = configuration.ignoreRules.first(where: { $0.matches(candidate) }) {
                return .ignored(reason: rule.reason)
            }
        }
        return configuration.reviewChecks.contains(check) ? .review : .failure
    }

    private func currentLayout() -> ScreenLayout {
        let navigationBar = app.navigationBars.firstMatch
        let tabs = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.buttons.allElementsBoundByIndex : []
        return ScreenLayout(
            window: app.windows.firstMatch.frame,
            navigationBar: navigationBar.exists ? navigationBar.frame : nil,
            tabBarTop: tabs.map(\.frame.minY).min(),
            tabLabels: Set(tabs.map(\.label)),
            pinnedControls: frames(of: configuration.pinnedControls),
            floatingControls: frames(of: configuration.floatingControls)
        )
    }

    /// One query for all identifiers: each query to the app is slow.
    private func frames(of identifiers: [String]) -> [String: CGRect] {
        guard !identifiers.isEmpty else { return [:] }
        let elements = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier IN %@", identifiers))
            .allElementsBoundByIndex
        return Dictionary(elements.map { ($0.identifier, $0.frame) }, uniquingKeysWith: { $0.union($1) })
    }

    // MARK: - Report

    /// The files are written again after each screen, so a test that stops halfway still leaves a report.
    private func saveReport(file: StaticString, line: UInt) {
        guard let folder = configuration.reportFolder else { return }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let base = folder.appendingPathComponent(report.name)
            try Data(report.markdown().utf8).write(to: base.appendingPathExtension("md"))
            try report.json().write(to: base.appendingPathExtension("json"))
        } catch {
            XCTFail("Could not save the accessibility report: \(error)", file: file, line: line)
        }
    }

    private func attach(_ attachment: XCTAttachment, name: String) {
        attachment.name = name
        attachment.lifetime = .keepAlways
        test.add(attachment)
    }
}

extension AuditCheck {
    init(_ type: XCUIAccessibilityAuditType) {
        switch type {
        case .contrast: self = .contrast
        case .elementDetection: self = .elementDetection
        case .sufficientElementDescription: self = .elementDescription
        case .hitRegion: self = .hitRegion
        case .dynamicType: self = .dynamicType
        case .textClipped: self = .textClipped
        case .trait: self = .trait
        default: self = .other
        }
    }
}

extension ElementSnapshot {
    @MainActor
    init(_ element: XCUIElement) {
        self.init(
            identifier: element.identifier,
            label: element.label,
            isButton: element.elementType == .button,
            isEnabled: element.isEnabled,
            frame: element.frame
        )
    }
}
#endif
