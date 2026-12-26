import CoreGraphics

/// Positions of the parts of a screen that can cover other content.
public struct ScreenLayout: Sendable {
    public var window: CGRect
    public var navigationBar: CGRect?
    /// Top edge of the tab bar buttons. On iOS 26 the frame of the tab bar itself can cover the whole screen.
    public var tabBarTop: CGFloat?
    public var tabLabels: Set<String>
    /// Controls that are pinned to the bottom above scrolling content, by identifier.
    public var pinnedControls: [String: CGRect]
    /// Buttons that float over content, by identifier.
    public var floatingControls: [String: CGRect]

    public init(
        window: CGRect,
        navigationBar: CGRect? = nil,
        tabBarTop: CGFloat? = nil,
        tabLabels: Set<String> = [],
        pinnedControls: [String: CGRect] = [:],
        floatingControls: [String: CGRect] = [:]
    ) {
        self.window = window
        self.navigationBar = navigationBar
        self.tabBarTop = tabBarTop
        self.tabLabels = tabLabels
        self.pinnedControls = pinnedControls
        self.floatingControls = floatingControls
    }
}

/// A reason not to act on a finding.
///
/// Rules never hide anything: an ignored finding stays in the report together with ``reason``.
public struct IgnoreRule: Sendable {
    /// Everything a rule can look at.
    public struct Candidate: Sendable {
        public let screen: String
        public let check: AuditCheck
        public let element: ElementSnapshot
        public let layout: ScreenLayout

        public init(screen: String, check: AuditCheck, element: ElementSnapshot, layout: ScreenLayout) {
            self.screen = screen
            self.check = check
            self.element = element
            self.layout = layout
        }
    }

    public let reason: String
    let matches: @Sendable (Candidate) -> Bool

    /// - Parameters:
    ///   - reason: Why the finding is not a problem. It is printed in the report.
    ///   - checks: Checks that the rule applies to.
    ///   - matches: Returns `true` if the finding should be ignored.
    public init(reason: String, checks: Set<AuditCheck>, matches: @escaping @Sendable (Candidate) -> Bool) {
        self.reason = reason
        self.matches = { checks.contains($0.check) && matches($0) }
    }
}

extension IgnoreRule {
    /// Contrast findings that are usually false: the audit measures pixels, so it also measures whatever
    /// covers the text or blurs it.
    public static let standard: [IgnoreRule] = [
        .disabledControl, .offScreen, .underPinnedControl, .underFloatingControl, .underTabBar(), .underTopEdge(),
    ]

    /// WCAG 1.4.3 has no contrast requirement for inactive controls.
    public static let disabledControl = IgnoreRule(reason: "disabled control", checks: [.contrast]) {
        !$0.element.isEnabled
    }

    /// The element is scrolled out, so the audit measures what is drawn in its place.
    public static let offScreen = IgnoreRule(reason: "not fully on screen", checks: [.contrast]) {
        !$0.layout.window.contains($0.element.frame)
    }

    /// A row goes under a control that is pinned to the bottom. Buttons that are part of the pinned panel
    /// are still checked.
    public static let underPinnedControl = IgnoreRule(reason: "partly under a pinned control", checks: [.contrast]) { candidate in
        let element = candidate.element
        guard candidate.layout.pinnedControls[element.identifier] == nil else { return false }
        return candidate.layout.pinnedControls.values.contains { pinned in
            guard element.frame.maxY > pinned.minY else { return false }
            return element.frame.minY < pinned.minY || !element.isButton
        }
    }

    public static let underFloatingControl = IgnoreRule(reason: "partly under a floating control", checks: [.contrast]) { candidate in
        candidate.layout.floatingControls.contains { identifier, frame in
            identifier != candidate.element.identifier && frame.intersects(candidate.element.frame)
        }
    }

    /// iOS 26 blurs content under the floating tab bar and slightly above it. The tabs are still checked.
    public static func underTabBar(clearance: CGFloat = 44) -> IgnoreRule {
        IgnoreRule(reason: "under the tab bar edge effect", checks: [.contrast]) { candidate in
            guard let top = candidate.layout.tabBarTop else { return false }
            if candidate.element.isButton, candidate.layout.tabLabels.contains(candidate.element.label) { return false }
            return candidate.element.frame.maxY > top - clearance
        }
    }

    /// iOS 26 blurs content that scrolls under the status bar and the navigation bar. The content of the
    /// navigation bar is still checked.
    public static func underTopEdge(statusBar: CGFloat = 60, clearance: CGFloat = 44) -> IgnoreRule {
        IgnoreRule(reason: "under the top edge effect", checks: [.contrast]) { candidate in
            let bar = candidate.layout.navigationBar
            if let bar, bar.contains(candidate.element.frame) { return false }
            return candidate.element.frame.minY < max(bar?.maxY ?? 0, statusBar) + clearance
        }
    }

    /// Accept one known issue, for example until its ticket is done.
    public static func knownIssue(screen: String, identifier: String, check: AuditCheck, reason: String) -> IgnoreRule {
        IgnoreRule(reason: reason, checks: [check]) {
            $0.screen == screen && $0.element.identifier == identifier
        }
    }
}
