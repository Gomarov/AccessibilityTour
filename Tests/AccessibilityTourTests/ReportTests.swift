import CoreGraphics
import XCTest
@testable import AccessibilityTour

final class ReportTests: XCTestCase {
    func testMarkdownGroupsFindingsByOutcome() {
        var report = Report(name: "light")
        report.add(screen: "sign-in", findings: [
            finding(.elementDescription, .failure),
            finding(.contrast, .review),
            finding(.contrast, .ignored(reason: "disabled control")),
        ])
        report.add(screen: "catalog", findings: [])

        let markdown = report.markdown()
        XCTAssertTrue(markdown.contains("2 screens · 1 to fix · 1 to review · 1 ignored"), markdown)
        XCTAssertTrue(markdown.contains("WCAG 4.1.2 Name, Role, Value, EN 11.4.1.2.1"), markdown)
        XCTAssertTrue(markdown.contains("| disabled control |"), markdown)
    }

    func testMarkdownHasNoEmptySections() {
        var report = Report(name: "light")
        report.add(screen: "sign-in", findings: [])
        XCTAssertFalse(report.markdown().contains("###"))
    }

    func testUnfinishedScreenIsMarkedInBothFormats() throws {
        var report = Report(name: "light")
        report.add(screen: "sign-in", findings: [])
        report.add(screen: "catalog", findings: [], isFinished: false)

        let markdown = report.markdown()
        XCTAssertTrue(markdown.contains("2 screens · 0 to fix · 0 to review · 0 ignored · 1 not finished"), markdown)
        XCTAssertTrue(markdown.contains("### Audit not finished"), markdown)
        XCTAssertTrue(markdown.contains("- catalog"), markdown)
        XCTAssertFalse(markdown.contains("- sign-in"), markdown)

        let decoded = try JSONDecoder().decode(Report.self, from: report.json())
        XCTAssertEqual(decoded.unfinishedScreens, ["catalog"])
    }

    func testLabelsCannotBreakTheTable() {
        var report = Report(name: "light")
        report.add(screen: "sign-in", findings: [finding(.trait, .failure, label: "One | two\nthree")])
        let rows = report.markdown().split(separator: "\n").filter { $0.hasPrefix("| sign-in") }
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(rows[0].contains("One \\| two three"))
    }

    func testJSONRoundTrip() throws {
        var report = Report(name: "light")
        report.add(screen: "sign-in", findings: [finding(.contrast, .ignored(reason: "off screen")), finding(.hitRegion, .failure)])
        let decoded = try JSONDecoder().decode(Report.self, from: report.json())
        XCTAssertEqual(decoded.findings, report.findings)
        XCTAssertEqual(decoded.screens, ["sign-in"])
    }

    func testMessageNamesTheScreenTheElementAndTheCriteria() {
        XCTAssertEqual(
            finding(.hitRegion, .failure, label: "Close").message,
            "sign-in: Summary — 'Close' [id] (WCAG 2.5.8)"
        )
    }

    private func finding(_ check: AuditCheck, _ outcome: Finding.Outcome, label: String = "Label") -> Finding {
        Finding(
            screen: "sign-in", check: check, summary: "Summary",
            element: ElementSnapshot(identifier: "id", label: label, frame: CGRect(x: 0, y: 0, width: 10, height: 10)),
            outcome: outcome
        )
    }
}
