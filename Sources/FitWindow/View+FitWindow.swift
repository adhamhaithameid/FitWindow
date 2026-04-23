import SwiftUI
import AppKit

// MARK: - Public API
//
// This file is the only surface most developers ever need to touch.
// Everything else in the package is an implementation detail.
//
// ──────────────────────────────────────────────────────────────────────────────
// QUICK REFERENCE
//
//  1-liner (zero-config):
//      .fitWindow()
//
//  Preset:
//      .fitWindow(.standard)
//      .fitWindow(.hud)
//      .fitWindow(.settings)
//
//  Custom:
//      .fitWindow(FitWindowConfiguration(minSize: CGSize(width: 500, height: 0)))
//
//  Smart scroll (only scrolls when content overflows):
//      FitScrollView { MyContent() }
//
//  Manual resize (call from anywhere on @MainActor):
//      FitWindow.resize(contentSize: measuredSize)
//      FitWindow.resize(contentSize: measuredSize, config: .hud)
// ──────────────────────────────────────────────────────────────────────────────

// MARK: - View modifier extensions

public extension View {

    /// Automatically resize the containing NSWindow so it fits this view's
    /// content. The window adapts whenever the content size changes.
    ///
    /// - Parameter config: Sizing constraints and behaviour. Defaults to `.exact`.
    ///
    /// Example:
    /// ```swift
    /// RootView()
    ///     .fitWindow(.standard)
    /// ```
    func fitWindow(_ config: FitWindowConfiguration = .exact) -> some View {
        modifier(FitWindowModifier(config: config))
    }
}

// MARK: - Imperative API (FitWindow namespace)

/// Namespace for imperative window-resizing helpers.
/// Useful when you already know the desired size and don't need the modifier.
public enum FitWindow {

    // ── Resize ────────────────────────────────────────────────────────────────

    /// Resize the app's key window to fit `contentSize`, applying `config`.
    @MainActor
    public static func resize(
        contentSize: CGSize,
        config: FitWindowConfiguration = .exact
    ) {
        WindowResizer.applyToKeyWindow(contentSize: contentSize, config: config)
    }

    /// Resize a specific `NSWindow` to fit `contentSize`, applying `config`.
    @MainActor
    public static func resize(
        window: NSWindow,
        contentSize: CGSize,
        config: FitWindowConfiguration = .exact
    ) {
        WindowResizer.apply(to: window, contentSize: contentSize, config: config)
    }

    // ── Screen info ───────────────────────────────────────────────────────────

    /// The visible frame of the screen containing the key window (or main screen).
    @MainActor
    public static var screenFrame: CGRect {
        WindowResizer.visibleScreenFrame(for: NSApp.keyWindow)
    }

    /// The current size of the key window's content area.
    @MainActor
    public static var currentContentSize: CGSize {
        NSApp.keyWindow?.contentView?.frame.size ?? .zero
    }
}

// MARK: - Axis.Set helper (used by FitScrollView)

extension Axis.Set {
    /// Returns `true` when the set includes the given single-axis value.
    func containsAxis(_ axis: Axis) -> Bool {
        switch axis {
        case .horizontal: return !intersection(.horizontal).isEmpty
        case .vertical:   return !intersection(.vertical).isEmpty
        }
    }
}
