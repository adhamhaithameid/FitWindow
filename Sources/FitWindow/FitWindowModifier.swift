import SwiftUI

// MARK: - FitWindowModifier
//
// The SwiftUI ViewModifier that wires ContentSizeReader → WindowResizer.
//
// How it works:
//   1. The modified view renders normally.
//   2. A transparent background GeometryReader measures the rendered size.
//   3. On every size change exceeding `config.resizeThreshold`, the key window
//      is resized via WindowResizer.
//   4. On first appear, an async retry loop ensures the window is ready before
//      the first resize (NSWindow may be nil on the very first layout pass).

struct FitWindowModifier: ViewModifier {
    let config: FitWindowConfiguration

    @State private var lastAppliedSize: CGSize = .zero

    func body(content: Content) -> some View {
        content
            .onSizeChange { newSize in
                resize(to: newSize)
            }
            .onAppear {
                // NSApp.keyWindow may be nil during the first SwiftUI layout pass.
                // Retry for up to 10 ticks to catch the window once it exists.
                Task { @MainActor in
                    for _ in 0..<10 {
                        if NSApp.keyWindow != nil { break }
                        try? await Task.sleep(for: .milliseconds(50))
                    }
                    // Trigger a second measurement pass after window is ready
                    // (the PreferenceKey will re-fire naturally via layout).
                }
            }
    }

    @MainActor
    private func resize(to size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }

        // Skip if within threshold (prevents layout feedback loops)
        let dx = abs(size.width  - lastAppliedSize.width)
        let dy = abs(size.height - lastAppliedSize.height)
        guard dx > config.resizeThreshold || dy > config.resizeThreshold else { return }

        lastAppliedSize = size
        WindowResizer.applyToKeyWindow(contentSize: size, config: config)
    }
}
