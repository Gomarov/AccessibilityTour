import CoreGraphics

/// What the audit knew about an element when it reported it.
public struct ElementSnapshot: Codable, Hashable, Sendable {
    public var identifier: String
    public var label: String
    public var isButton: Bool
    public var isEnabled: Bool
    public var frame: CGRect

    public init(identifier: String = "", label: String = "", isButton: Bool = false, isEnabled: Bool = true, frame: CGRect) {
        self.identifier = identifier
        self.label = label
        self.isButton = isButton
        self.isEnabled = isEnabled
        self.frame = frame
    }
}

/// One issue from the audit and what the tour decided to do with it.
public struct Finding: Codable, Hashable, Sendable {
    public enum Outcome: Codable, Hashable, Sendable {
        /// Fails the test.
        case failure
        /// Does not fail the test. A person should compare it with the screenshot.
        case review
        /// Matched an ``IgnoreRule``. It stays in the report with the reason.
        case ignored(reason: String)
    }

    public let screen: String
    public let check: AuditCheck
    /// Apple's short description of the issue.
    public let summary: String
    /// `nil` if the audit did not name an element. This is common for `hitRegion` in SwiftUI.
    public let element: ElementSnapshot?
    public let outcome: Outcome

    public init(screen: String, check: AuditCheck, summary: String, element: ElementSnapshot?, outcome: Outcome) {
        self.screen = screen
        self.check = check
        self.summary = summary
        self.element = element
        self.outcome = outcome
    }

    /// Text for the test log, for example `sign-in: Element has no description — 'close' (WCAG 1.1.1, 4.1.2)`.
    public var message: String {
        var text = "\(screen): \(summary)"
        if let element {
            text += " — \(element.displayName)"
        }
        let criteria = check.relatedCriteria.map(\.wcag)
        if !criteria.isEmpty {
            text += " (WCAG \(criteria.joined(separator: ", ")))"
        }
        return text
    }
}

extension ElementSnapshot {
    /// The best name for a person who looks for the element: label, then identifier, then position.
    var displayName: String {
        if !label.isEmpty, !identifier.isEmpty { return "'\(label)' [\(identifier)]" }
        if !label.isEmpty { return "'\(label)'" }
        if !identifier.isEmpty { return "[\(identifier)]" }
        return "element at x \(Int(frame.minX)), y \(Int(frame.minY)), \(Int(frame.width))×\(Int(frame.height))"
    }
}
