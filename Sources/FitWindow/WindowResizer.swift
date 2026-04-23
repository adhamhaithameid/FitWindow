import AppKit
import SwiftUI

// MARK: - WindowResizer
//
// The NSWindow manipulation engine. Stateless — call `apply(to:contentSize:config:)`
// from any context. All work is @MainActor because NSWindow is not thread-safe.
//
// Design principles:
//   • Uses setContentSize — works with all NSWindowStyle options (title bar, hiddenTitleBar, etc.)
//   • Adjusts the frame origin so the top-left corner stays fixed (macOS convention)
//   • Clamps to the screen's visible frame so the window never goes off-screen
//   • Skips resize when delta < config.resizeThreshold (prevents layout feedback loops)

public enum WindowResizer {

    // MARK: - Primary entry point

    /// Resize `window` so its content area fits `contentSize`, applying all
    /// constraints from `config`. Safe to call repeatedly — debounced internally
    /// via `resizeThreshold`.
    @MainActor
    public static func apply(
        to window: NSWindow,
        contentSize: CGSize,
        config: FitWindowConfiguration
    ) {
        guard contentSize.width > 0, contentSize.height > 0 else { return }

        let screen = window.screen ?? NSScreen.main
        guard let screen else { return }

        let screenFrame = screen.visibleFrame

        // ── Compute target content size ───────────────────────────────────────
        let padding = config.contentPadding
        var w = contentSize.width  + padding.leading + padding.trailing
        var h = contentSize.height + padding.top     + padding.bottom

        // Min constraints
        if config.minSize.width  > 0 { w = max(w, config.minSize.width)  }
        if config.minSize.height > 0 { h = max(h, config.minSize.height) }

        // Max constraints
        if config.maxSize.width  > 0 { w = min(w, config.maxSize.width)  }
        if config.maxSize.height > 0 { h = min(h, config.maxSize.height) }

        // Screen fraction ceiling
        w = min(w, screenFrame.width  * config.maxScreenFraction)
        h = min(h, screenFrame.height * config.maxScreenFraction)

        let targetContentSize = CGSize(width: ceil(w), height: ceil(h))

        // ── Guard: skip if already within threshold ───────────────────────────
        let currentContentSize = window.contentView?.frame.size ?? window.frame.size
        let dx = abs(currentContentSize.width  - targetContentSize.width)
        let dy = abs(currentContentSize.height - targetContentSize.height)
        guard dx > config.resizeThreshold || dy > config.resizeThreshold else { return }

        // ── Compute new window frame ──────────────────────────────────────────
        // macOS keeps the top-left origin fixed — adjust y when height changes.
        var newFrame = window.frame
        let heightDelta = targetContentSize.height - currentContentSize.height

        // For windows with a title bar, setContentSize handles the math for us.
        // We compute the frame manually so we can also clamp to screen bounds.
        let titleBarHeight = window.frame.height - (window.contentView?.frame.height ?? window.frame.height)
        newFrame.size = CGSize(
            width:  targetContentSize.width,
            height: targetContentSize.height + titleBarHeight
        )
        // Keep top-left in place (adjust origin.y downward when taller)
        newFrame.origin.y -= heightDelta

        // Clamp entire frame to screen
        newFrame = clamped(newFrame, to: screenFrame)

        // ── Apply ─────────────────────────────────────────────────────────────
        if config.animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = config.animationDuration
                ctx.allowsImplicitAnimation = true
                window.animator().setFrame(newFrame, display: true)
            }
        } else {
            window.setFrame(newFrame, display: true)
        }

        if config.keepCentered {
            window.center()
        }
    }

    // MARK: - Convenience: find and resize the key/frontmost window

    /// Finds the app's key window (falling back to the first visible window)
    /// and resizes it. Safe to call with no arguments when there's only one window.
    @MainActor
    public static func applyToKeyWindow(
        contentSize: CGSize,
        config: FitWindowConfiguration
    ) {
        guard let window = NSApp.keyWindow
                        ?? NSApp.windows.first(where: { $0.isVisible })
        else { return }
        apply(to: window, contentSize: contentSize, config: config)
    }

    // MARK: - Screen info helpers

    /// Returns the visible screen frame for the given window (or the main screen).
    @MainActor
    public static func visibleScreenFrame(for window: NSWindow? = nil) -> CGRect {
        let screen = window?.screen ?? NSScreen.main
        return screen?.visibleFrame ?? .zero
    }

    // MARK: - Private helpers

    private static func clamped(_ frame: CGRect, to screen: CGRect) -> CGRect {
        var f = frame
        if f.maxX > screen.maxX { f.origin.x = screen.maxX - f.width  }
        if f.minX < screen.minX { f.origin.x = screen.minX             }
        if f.maxY > screen.maxY { f.origin.y = screen.maxY - f.height  }
        if f.minY < screen.minY { f.origin.y = screen.minY             }
        return f
    }
}
