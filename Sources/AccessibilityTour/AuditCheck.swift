/// A check of Apple's accessibility audit, in a form that can be saved in a report.
public enum AuditCheck: String, Codable, CaseIterable, Sendable {
    case contrast
    case elementDetection
    case elementDescription
    case hitRegion
    case dynamicType
    case textClipped
    case trait
    /// A check that this version of the package does not know.
    case other
}

/// A success criterion that a finding is related to.
public struct Criterion: Codable, Hashable, Sendable {
    /// Number in WCAG 2.2, for example `1.4.3`.
    public let wcag: String
    public let name: String
    /// Clause of EN 301 549 V3.2.1 for software. `nil` if that version has no such requirement.
    public let en301549: String?
}

extension AuditCheck {
    /// Where to start reading about the finding. It is a hint, not a verdict: Apple's audit does not test
    /// against WCAG, and its thresholds can differ. For example, `hitRegion` can report a control that is
    /// large enough for WCAG 2.5.8.
    public var relatedCriteria: [Criterion] {
        switch self {
        case .contrast:
            [.contrastMinimum]
        case .elementDetection:
            [.infoAndRelationships, .nameRoleValue]
        case .elementDescription:
            [.nonTextContent, .nameRoleValue]
        case .hitRegion:
            [.targetSizeMinimum]
        case .dynamicType, .textClipped:
            [.resizeText]
        case .trait:
            [.nameRoleValue]
        case .other:
            []
        }
    }
}

extension Criterion {
    static let nonTextContent = Criterion(wcag: "1.1.1", name: "Non-text Content", en301549: "11.1.1.1.1")
    static let infoAndRelationships = Criterion(wcag: "1.3.1", name: "Info and Relationships", en301549: "11.1.3.1.1")
    static let contrastMinimum = Criterion(wcag: "1.4.3", name: "Contrast (Minimum)", en301549: "11.1.4.3")
    static let resizeText = Criterion(wcag: "1.4.4", name: "Resize Text", en301549: "11.1.4.4.1")
    static let targetSizeMinimum = Criterion(wcag: "2.5.8", name: "Target Size (Minimum)", en301549: nil)
    static let nameRoleValue = Criterion(wcag: "4.1.2", name: "Name, Role, Value", en301549: "11.4.1.2.1")
}
