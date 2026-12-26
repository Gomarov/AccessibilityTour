import XCTest
@testable import AccessibilityTour

final class AuditRetryTests: XCTestCase {
    private let timeout = NSError(domain: "com.apple.xcode.xctest.accessibilityAudit", code: -56)

    func testTimeoutIsRetriedAndPartialFindingsAreDropped() {
        var attempts = 0
        let result = AuditRetry.run(retries: 1) { findings in
            attempts += 1
            findings.append(finding("attempt \(attempts)"))
            if attempts == 1 { throw timeout }
        }
        XCTAssertEqual(attempts, 2)
        XCTAssertNil(result.error)
        XCTAssertEqual(result.findings.map(\.summary), ["attempt 2"])
    }

    func testSecondTimeoutIsReportedWithTheFindingsOfTheLastAttempt() {
        var attempts = 0
        let result = AuditRetry.run(retries: 1) { findings in
            attempts += 1
            findings.append(finding("attempt \(attempts)"))
            throw timeout
        }
        XCTAssertEqual(attempts, 2)
        XCTAssertEqual(result.error as NSError?, timeout)
        XCTAssertEqual(result.findings.map(\.summary), ["attempt 2"])
    }

    func testNoRetryWithoutATimeout() {
        let other = NSError(domain: timeout.domain, code: -1)
        for error in [nil, other] {
            var attempts = 0
            let result = AuditRetry.run(retries: 1) { _ in
                attempts += 1
                if let error { throw error }
            }
            XCTAssertEqual(attempts, 1)
            XCTAssertEqual(result.error as NSError?, error)
        }
    }

    func testRetriesCanBeTurnedOff() {
        var attempts = 0
        let result = AuditRetry.run(retries: 0) { _ in
            attempts += 1
            throw timeout
        }
        XCTAssertEqual(attempts, 1)
        XCTAssertNotNil(result.error)
    }

    private func finding(_ summary: String) -> Finding {
        Finding(screen: "catalog", check: .hitRegion, summary: summary, element: nil, outcome: .failure)
    }
}
