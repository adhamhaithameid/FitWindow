import SwiftUI

// MARK: - FitScrollView
//
// A scroll view that is *conditionally* scrollable:
//   • When content height ≤ available height → renders flat (no scroll chrome).
//   • When content height >  available height → wraps in ScrollView.
//
// This prevents bad UX where a short page is wrapped in a scrollable container
// that shows unnecessary scroll indicators or allows accidental over-scrolling.
//
// Usage:
//   FitScrollView {
//       MyContent()
//   }
//
//   // Horizontal axis, always visible indicators:
//   FitScrollView(axes: .horizontal, showsIndicators: true) {
//       MyContent()
//   }

public struct FitScrollView<Content: View>: View {
    // ── Parameters ────────────────────────────────────────────────────────────
    public var axes: Axis.Set
    public var showsIndicators: Bool
    @ViewBuilder public var content: () -> Content

    // ── State ─────────────────────────────────────────────────────────────────
    @State private var contentHeight:    CGFloat = 0
    @State private var availableHeight:  CGFloat = 0
    @State private var contentWidth:     CGFloat = 0
    @State private var availableWidth:   CGFloat = 0

    // ── Init ──────────────────────────────────────────────────────────────────
    public init(
        axes: Axis.Set = .vertical,
        showsIndicators: Bool = true,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.axes             = axes
        self.showsIndicators  = showsIndicators
        self.content          = content
    }

    // ── Body ──────────────────────────────────────────────────────────────────
    public var body: some View {
        let needsVerticalScroll   = axes.contains(.vertical)   && contentHeight  > availableHeight  + 1
        let needsHorizontalScroll = axes.contains(.horizontal) && contentWidth   > availableWidth   + 1
        let needsScroll           = needsVerticalScroll || needsHorizontalScroll

        GeometryReader { proxy in
            Group {
                if needsScroll {
                    ScrollView(effectiveAxes, showsIndicators: showsIndicators) {
                        measuredContent
                    }
                } else {
                    measuredContent
                }
            }
            .onAppear {
                availableHeight = proxy.size.height
                availableWidth  = proxy.size.width
            }
            .onChange(of: proxy.size) { newSize in
                availableHeight = newSize.height
                availableWidth  = newSize.width
            }
        }
    }

    // ── Helpers ───────────────────────────────────────────────────────────────

    private var effectiveAxes: Axis.Set {
        let needsV = axes.contains(.vertical)   && contentHeight > availableHeight + 1
        let needsH = axes.contains(.horizontal) && contentWidth  > availableWidth  + 1
        var result: Axis.Set = []
        if needsV { result.insert(.vertical) }
        if needsH { result.insert(.horizontal) }
        return result.isEmpty ? axes : result
    }

    private var measuredContent: some View {
        content()
            .onIdealSizeChange { size in
                contentHeight = size.height
                contentWidth  = size.width
            }
    }
}

// MARK: - Convenience alias for vertical-only usage

extension FitScrollView where Content: View {
    /// Creates a vertical FitScrollView — the most common case.
    public static func vertical(
        showsIndicators: Bool = true,
        @ViewBuilder content: @escaping () -> Content
    ) -> FitScrollView {
        FitScrollView(axes: .vertical, showsIndicators: showsIndicators, content: content)
    }
}
