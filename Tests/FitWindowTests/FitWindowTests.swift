import XCTest
@testable import FitWindow
import SwiftUI

@MainActor
final class FitWindowTests: XCTestCase {

    // MARK: - FitWindowConfiguration

    func test_defaultConfiguration_hasExpectedValues() {
        let config = FitWindowConfiguration()
        XCTAssertEqual(config.minSize, .zero)
        XCTAssertEqual(config.maxSize, .zero)
        XCTAssertEqual(config.maxScreenFraction, 0.90, accuracy: 0.001)
        XCTAssertTrue(config.animated)
        XCTAssertFalse(config.keepCentered)
        XCTAssertEqual(config.resizeThreshold, 1.0, accuracy: 0.01)
        XCTAssertTrue(config.enableSmartScroll)
    }

    func test_screenFractionClamping_belowMinIsRaisedTo01() {
        let config = FitWindowConfiguration(maxScreenFraction: -1)
        XCTAssertGreaterThanOrEqual(config.maxScreenFraction, 0.1)
    }

    func test_screenFractionClamping_aboveMaxIsCappedAt1() {
        let config = FitWindowConfiguration(maxScreenFraction: 99)
        XCTAssertLessThanOrEqual(config.maxScreenFraction, 1.0)
    }

    func test_presets_exist_andHaveDifferentMinSizes() {
        XCTAssertEqual(FitWindowConfiguration.exact.minSize,    .zero)
        XCTAssertGreaterThan(FitWindowConfiguration.standard.minSize.width, 0)
        XCTAssertGreaterThan(FitWindowConfiguration.settings.minSize.width, 0)
    }

    func test_preset_hud_isCentered() {
        XCTAssertTrue(FitWindowConfiguration.hud.keepCentered)
        XCTAssertFalse(FitWindowConfiguration.hud.enableSmartScroll)
    }

    // MARK: - WindowResizer constraints

    func test_windowResizer_appliesMinWidth() {
        let window = makeTestWindow(contentSize: CGSize(width: 100, height: 100))
        let config = FitWindowConfiguration(
            minSize: CGSize(width: 500, height: 0),
            animated: false
        )
        WindowResizer.apply(to: window, contentSize: CGSize(width: 100, height: 100), config: config)
        XCTAssertGreaterThanOrEqual(window.frame.width, 500,
            "Window width should be at least minSize.width")
        window.close()
    }

    func test_windowResizer_appliesMaxHeight() {
        let window = makeTestWindow(contentSize: CGSize(width: 400, height: 400))
        let config = FitWindowConfiguration(
            maxSize: CGSize(width: 0, height: 200),
            animated: false
        )
        WindowResizer.apply(to: window, contentSize: CGSize(width: 400, height: 800), config: config)
        // Allow title-bar headroom (≤ 40pt)
        XCTAssertLessThanOrEqual(window.frame.height, 240,
            "Window height should be capped at maxSize.height + title bar")
        window.close()
    }

    func test_windowResizer_doesNotResizeBelowThreshold() {
        let window = makeTestWindow(contentSize: CGSize(width: 400, height: 300))
        let originalFrame = window.frame
        let config = FitWindowConfiguration(
            animated: false,
            resizeThreshold: 10
        )
        // Supply same size — should be a no-op
        WindowResizer.apply(to: window, contentSize: CGSize(width: 400, height: 300), config: config)
        XCTAssertEqual(window.frame.size.width,  originalFrame.size.width,  accuracy: 0.1)
        XCTAssertEqual(window.frame.size.height, originalFrame.size.height, accuracy: 0.1)
        window.close()
    }

    func test_windowResizer_ignoresZeroSize() {
        let window = makeTestWindow(contentSize: CGSize(width: 400, height: 300))
        let originalFrame = window.frame
        WindowResizer.apply(to: window, contentSize: .zero, config: .exact)
        XCTAssertEqual(window.frame.size.width,  originalFrame.size.width,  accuracy: 0.1)
        XCTAssertEqual(window.frame.size.height, originalFrame.size.height, accuracy: 0.1)
        window.close()
    }

    func test_windowResizer_screenFractionClamp() {
        let window = makeTestWindow(contentSize: CGSize(width: 400, height: 300))
        let screen = NSScreen.main!.visibleFrame
        let config = FitWindowConfiguration(
            maxScreenFraction: 0.5,
            animated: false
        )
        // Request a massive content size
        WindowResizer.apply(to: window, contentSize: CGSize(width: 9999, height: 9999), config: config)
        let titleBarHeadroom: CGFloat = 50 // NSWindow title bar is ~28pt; give 50pt headroom
        XCTAssertLessThanOrEqual(window.frame.width,  screen.width  * 0.5 + titleBarHeadroom)
        XCTAssertLessThanOrEqual(window.frame.height, screen.height * 0.5 + titleBarHeadroom)
        window.close()
    }

    // MARK: - Helpers

    private func makeTestWindow(contentSize: CGSize) -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: CGPoint(x: 100, y: 100), size: contentSize),
            styleMask: [.titled, .resizable],
            backing: .buffered,
            defer: false
        )
        window.orderFront(nil)
        return window
    }
}
