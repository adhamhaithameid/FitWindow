import SwiftUI

// MARK: - ContentSizeReader
//
// Measures a SwiftUI view's *ideal* (intrinsic) content size using the
// PreferenceKey pattern.
//
// Key insight: wrapping in .fixedSize(horizontal:vertical:) before applying
// the GeometryReader background forces the view to lay out at its ideal size
// rather than filling all offered space. This gives us the true content height.

// ── Preference Key ────────────────────────────────────────────────────────────

struct ContentSizePreferenceKey: PreferenceKey {
    static let defaultValue: CGSize = .zero

    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let n = nextValue()
        // Take the largest reported size to handle multi-pass layout.
        if n.width > value.width || n.height > value.height {
            value = n
        }
    }
}

// ── ViewModifier ──────────────────────────────────────────────────────────────

/// Attaches a transparent size-measuring background to any view and reports
/// the measured CGSize via `onChange`.
struct ContentSizeReaderModifier: ViewModifier {
    /// Called on the **main actor** whenever the content size changes.
    let onChange: @MainActor (CGSize) -> Void

    func body(content: Content) -> some View {
        content
            .background(
                // A clear view that fills exactly the space the parent uses.
                GeometryReader { geo in
                    Color.clear
                        .preference(
                            key: ContentSizePreferenceKey.self,
                            value: geo.size
                        )
                }
            )
            .onPreferenceChange(ContentSizePreferenceKey.self) { size in
                guard size.width > 0, size.height > 0 else { return }
                Task { @MainActor in onChange(size) }
            }
    }
}

// ── Ideal-size variant ────────────────────────────────────────────────────────

/// Measures the view's *ideal* height by wrapping it in `.fixedSize` before
/// attaching the reader. Useful when the view is inside an expanding container
/// (e.g. GeometryReader or ScrollView) that would otherwise stretch it.
struct IdealContentSizeReaderModifier: ViewModifier {
    let onChange: @MainActor (CGSize) -> Void

    func body(content: Content) -> some View {
        content
            .fixedSize(horizontal: false, vertical: true)
            .background(
                GeometryReader { geo in
                    Color.clear
                        .preference(
                            key: ContentSizePreferenceKey.self,
                            value: geo.size
                        )
                }
            )
            .onPreferenceChange(ContentSizePreferenceKey.self) { size in
                guard size.width > 0, size.height > 0 else { return }
                Task { @MainActor in onChange(size) }
            }
    }
}

// ── Convenience extensions ────────────────────────────────────────────────────

extension View {
    /// Report this view's rendered size whenever it changes.
    func onSizeChange(_ action: @MainActor @escaping (CGSize) -> Void) -> some View {
        modifier(ContentSizeReaderModifier(onChange: action))
    }

    /// Report this view's *ideal* (intrinsic) size, bypassing any offered space.
    func onIdealSizeChange(_ action: @MainActor @escaping (CGSize) -> Void) -> some View {
        modifier(IdealContentSizeReaderModifier(onChange: action))
    }
}
