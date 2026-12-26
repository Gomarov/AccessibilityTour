/// Text size and color scheme for a launch.
public struct Appearance: Hashable, Sendable {
    /// Text sizes of iOS. Raw values are the names of `UIContentSizeCategory`.
    public enum TextSize: String, CaseIterable, Sendable {
        case standard = "UICTContentSizeCategoryL"
        case accessibility1 = "UICTContentSizeCategoryAccessibilityM"
        case accessibility2 = "UICTContentSizeCategoryAccessibilityL"
        case accessibility3 = "UICTContentSizeCategoryAccessibilityXL"
        case accessibility4 = "UICTContentSizeCategoryAccessibilityXXL"
        /// The largest size a person can choose, also called AX5.
        case accessibility5 = "UICTContentSizeCategoryAccessibilityXXXL"
    }

    public var textSize: TextSize
    public var isDark: Bool

    public init(textSize: TextSize = .standard, isDark: Bool = false) {
        self.textSize = textSize
        self.isDark = isDark
    }

    public static let standard = Appearance()
    public static let largeTextDark = Appearance(textSize: .accessibility5, isDark: true)

    var launchArguments: [String] {
        ["-UIPreferredContentSizeCategoryName", textSize.rawValue]
    }
}

#if os(iOS)
import XCTest

extension XCUIApplication {
    /// Launches the app with this text size and color scheme. The app needs no code for it.
    ///
    /// The color scheme is a setting of the whole device, so it stays after the test.
    @MainActor
    public func launch(with appearance: Appearance) {
        XCUIDevice.shared.appearance = appearance.isDark ? .dark : .light
        launchArguments += appearance.launchArguments
        launch()
    }
}
#endif
