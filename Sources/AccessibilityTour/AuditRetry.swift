import Foundation

/// Runs an audit again if Apple's audit timed out, which happens on slow CI machines.
enum AuditRetry {
    /// - Parameter attempt: One audit. It adds what it finds to the array, also when it throws later.
    /// - Returns: The findings of the last attempt only, so nothing is counted twice, and its error if it did not finish.
    static func run(
        retries: Int,
        attempt: (inout [Finding]) throws -> Void
    ) -> (findings: [Finding], error: (any Error)?) {
        var retriesLeft = retries
        while true {
            var findings: [Finding] = []
            do {
                try attempt(&findings)
                return (findings, nil)
            } catch {
                guard retriesLeft > 0, isTimeout(error) else { return (findings, error) }
                retriesLeft -= 1
            }
        }
    }

    /// XCTest has no public constant for "Audit failed to complete in time".
    static func isTimeout(_ error: any Error) -> Bool {
        let error = error as NSError
        return error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56
    }
}
