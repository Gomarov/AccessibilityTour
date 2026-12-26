import Foundation

/// Everything one tour found.
public struct Report: Codable, Sendable {
    /// Name of the tour, for example `L-light`.
    public let name: String
    public private(set) var screens: [String] = []
    public private(set) var findings: [Finding] = []
    /// Screens where the audit stopped with an error. Their findings can be incomplete.
    public private(set) var unfinishedScreens: [String] = []

    public init(name: String) {
        self.name = name
    }

    public mutating func add(screen: String, findings newFindings: [Finding], isFinished: Bool = true) {
        screens.append(screen)
        findings += newFindings
        if !isFinished { unfinishedScreens.append(screen) }
    }

    public var failures: [Finding] {
        findings.filter { $0.outcome == .failure }
    }

    public var needsReview: [Finding] {
        findings.filter { $0.outcome == .review }
    }

    public var ignored: [Finding] {
        findings.filter {
            if case .ignored = $0.outcome { true } else { false }
        }
    }

    public func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }

    /// Markdown for a pull request comment or a CI job summary.
    public func markdown() -> String {
        var summary = "\(screens.count) screens · \(failures.count) to fix · \(needsReview.count) to review · \(ignored.count) ignored"
        if !unfinishedScreens.isEmpty { summary += " · \(unfinishedScreens.count) not finished" }
        var lines = ["## Accessibility tour: \(name)", "", summary]
        if !unfinishedScreens.isEmpty {
            lines += ["", "### Audit not finished", "", "Findings for these screens can be missing. Run the tour again.", ""]
            lines += unfinishedScreens.map { "- \(Self.escaped($0))" }
        }
        lines += section("To fix", failures)
        lines += section("To review by hand", needsReview)
        lines += section("Ignored", ignored, showsReason: true)
        lines += ["", "_Automated checks find only some of the problems. Test with VoiceOver and large text too._", ""]
        return lines.joined(separator: "\n")
    }

    private func section(_ title: String, _ findings: [Finding], showsReason: Bool = false) -> [String] {
        guard !findings.isEmpty else { return [] }
        let last = showsReason ? "Reason" : "Related criteria (WCAG 2.2, EN 301 549 V3.2.1)"
        return ["", "### \(title)", "", "| Screen | Issue | Element | \(last) |", "|---|---|---|---|"] + findings.map { finding in
            var detail = finding.check.relatedCriteria.map(\.markdown).joined(separator: "<br>")
            if case let .ignored(reason) = finding.outcome { detail = reason }
            let cells = [finding.screen, finding.summary, finding.element?.displayName ?? "not named by the audit", detail]
            return "| " + cells.map(Self.escaped).joined(separator: " | ") + " |"
        }
    }

    /// Labels come from the app and can contain anything, including table separators and line breaks.
    private static func escaped(_ cell: String) -> String {
        cell.replacingOccurrences(of: "|", with: "\\|")
            .components(separatedBy: .newlines)
            .joined(separator: " ")
    }
}

extension Criterion {
    var markdown: String {
        "WCAG \(wcag) \(name)" + (en301549.map { ", EN \($0)" } ?? ", not in EN V3.2.1")
    }
}
