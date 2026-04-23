import SwiftUI

// MARK: - FitWindowConfiguration
//
// Drop-in configuration struct. All parameters have sensible defaults —
// calling `.fitWindow()` with no arguments works out of the box.
//
// Usage:
//   .fitWindow()                          // zero-config
//   .fitWindow(.standard)                 // preset
//   .fitWindow(FitWindowConfiguration(…)) // custom

public struct FitWindowConfiguration: Sendable {

    // ── Size constraints ──────────────────────────────────────────────────────

    /// Minimum allowed window content size. `0` means "no limit" for that axis.
    public var minSize: CGSize

    /// Maximum allowed window content size. `0` means "no limit" for that axis.
    public var maxSize: CGSize

    /// Hard ceiling as a fraction of the screen's visible area (0.1 … 1.0).
    /// Prevents the window from spilling off-screen on small displays.
    public var maxScreenFraction: CGFloat

    // ── Padding ───────────────────────────────────────────────────────────────

    /// Extra insets added to the measured content size before applying it to
    /// the window. Use this to account for custom chrome, decorations, or
    /// breathing room that lives outside the measured view hierarchy.
    public var contentPadding: EdgeInsets

    // ── Behaviour ─────────────────────────────────────────────────────────────

    /// Animate the window resize transition.
    public var animated: Bool

    /// Duration of the animated resize (seconds). Ignored when `animated` is false.
    public var animationDuration: TimeInterval

    /// Re-center the window on its screen after every resize.
    public var keepCentered: Bool

    /// Minimum size-change (in points) required to trigger a resize.
    /// Absorbs sub-pixel layout noise and prevents feedback loops.
    public var resizeThreshold: CGFloat

    /// When `true`, `FitScrollView` will add a `ScrollView` only when the
    /// measured content height exceeds the available window height.
    /// When `false`, `FitScrollView` never scrolls.
    public var enableSmartScroll: Bool

    // ── Init ──────────────────────────────────────────────────────────────────

    public init(
        minSize:           CGSize       = .zero,
        maxSize:           CGSize       = .zero,
        maxScreenFraction: CGFloat      = 0.90,
        contentPadding:    EdgeInsets   = EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0),
        animated:          Bool         = false,   // instant by default — resize animation is distracting
        animationDuration: TimeInterval = 0.22,
        keepCentered:      Bool         = false,
        resizeThreshold:   CGFloat      = 1.0,
        enableSmartScroll: Bool         = true
    ) {
        self.minSize           = minSize
        self.maxSize           = maxSize
        self.maxScreenFraction = max(0.1, min(1.0, maxScreenFraction))
        self.contentPadding    = contentPadding
        self.animated          = animated
        self.animationDuration = animationDuration
        self.keepCentered      = keepCentered
        self.resizeThreshold   = resizeThreshold
        self.enableSmartScroll = enableSmartScroll
    }

    // ── Presets ───────────────────────────────────────────────────────────────

    /// Window snaps exactly to content — no extra padding, no constraints.
    public static let exact = FitWindowConfiguration()

    /// Standard macOS utility — sensible minimum width, comfortable fraction.
    public static let standard = FitWindowConfiguration(
        minSize: CGSize(width: 400, height: 0),
        maxScreenFraction: 0.85,
        contentPadding: EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0)
    )

    /// Compact floating HUD — stays small, always centered.
    public static let hud = FitWindowConfiguration(
        maxScreenFraction: 0.50,
        keepCentered: true,
        enableSmartScroll: false
    )

    /// Settings / preferences panel — wider minimum, scrolls gracefully.
    public static let settings = FitWindowConfiguration(
        minSize: CGSize(width: 500, height: 0),
        maxSize: CGSize(width: 750, height: 0),
        maxScreenFraction: 0.80,
        enableSmartScroll: true
    )

    /// Full-screen-adjacent panel — occupies most of the screen.
    public static let expansive = FitWindowConfiguration(
        maxScreenFraction: 0.95
    )
}
