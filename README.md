# FitWindow

> **A tiny Swift Package that measures your SwiftUI view's content size and resizes the NSWindow to fit — automatically.**

[![CI](https://github.com/adhamhaithameid/FitWindow/actions/workflows/ci.yml/badge.svg)](https://github.com/adhamhaithameid/FitWindow/actions)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange)
![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen)

---

## The problem it solves

SwiftUI on macOS doesn't automatically resize a window to its content unless
you use `.windowResizability(.contentSize)` — but even then, fixed frame
modifiers fight it, and scroll views kick in for short content (bad UX).

**FitWindow** solves all three:

1. **Measures** the actual rendered content size via a `PreferenceKey` + background `GeometryReader`.
2. **Resizes** `NSWindow` to fit, with min/max constraints and screen-fraction clamping.
3. **Scrolls only when needed** via `FitScrollView` — no scroll chrome on short pages.

---

## Installation

### Swift Package Manager

```swift
// In Package.swift
dependencies: [
    .package(url: "https://github.com/adhamhaithameid/FitWindow.git", from: "1.0.0")
],
targets: [
    .target(name: "YourApp", dependencies: ["FitWindow"])
]
```

Or in Xcode: **File → Add Package Dependencies** → paste the URL.

---

## Usage

### 1. Zero-config (one line)

```swift
import FitWindow

struct ContentView: View {
    var body: some View {
        MyContent()
            .fitWindow()   // ← that's it
    }
}
```

### 2. Use a preset

```swift
MyContent()
    .fitWindow(.standard)   // min width 400, 85% screen max
    .fitWindow(.hud)        // small, centered, no scroll
    .fitWindow(.settings)   // wider min, scrolls gracefully
```

### 3. Full custom configuration

```swift
MyContent()
    .fitWindow(FitWindowConfiguration(
        minSize:           CGSize(width: 500, height: 0), // 0 = no limit
        maxSize:           CGSize(width: 900, height: 0),
        maxScreenFraction: 0.80,
        contentPadding:    EdgeInsets(top: 0, leading: 0, bottom: 16, trailing: 0),
        animated:          true,
        animationDuration: 0.22,
        keepCentered:      false,
        resizeThreshold:   1.0,
        enableSmartScroll: true
    ))
```

### 4. Smart scroll — only scrolls when content overflows

```swift
FitScrollView {
    MyPotentiallyLongContent()
}

// Horizontal axis:
FitScrollView(axes: .horizontal) {
    MyWideContent()
}
```

### 5. Imperative API (call from anywhere on `@MainActor`)

```swift
// Resize key window to a known size
FitWindow.resize(contentSize: CGSize(width: 600, height: 400))

// Resize a specific NSWindow
FitWindow.resize(window: myWindow, contentSize: size, config: .hud)

// Query current state
let screen  = FitWindow.screenFrame
let current = FitWindow.currentContentSize
```

---

## Configuration reference

| Property | Type | Default | Description |
|---|---|---|---|
| `minSize` | `CGSize` | `.zero` | Minimum content size (0 = no limit per axis) |
| `maxSize` | `CGSize` | `.zero` | Maximum content size (0 = no limit per axis) |
| `maxScreenFraction` | `CGFloat` | `0.90` | Max fraction of visible screen area |
| `contentPadding` | `EdgeInsets` | `.zero` | Extra insets added to measured size |
| `animated` | `Bool` | `true` | Animate resize transition |
| `animationDuration` | `TimeInterval` | `0.22` | Duration (seconds) when animated |
| `keepCentered` | `Bool` | `false` | Re-center window on screen after resize |
| `resizeThreshold` | `CGFloat` | `1.0` | Min change (pts) to trigger resize |
| `enableSmartScroll` | `Bool` | `true` | `FitScrollView` scroll when overflowing |

### Built-in presets

| Preset | Description |
|---|---|
| `.exact` | Snaps to content exactly — zero extra constraints |
| `.standard` | min width 400, 85% screen max, bottom padding 8pt |
| `.hud` | 50% screen max, always centered, never scrolls |
| `.settings` | min 500, max 750, 80% screen max, smart scroll |
| `.expansive` | 95% screen max |

---

## How it works

```
SwiftUI layout pass
      │
      ▼
ContentSizeReaderModifier          (background GeometryReader + PreferenceKey)
      │  reports CGSize
      ▼
FitWindowModifier                  (threshold guard, retry on nil window)
      │  calls
      ▼
WindowResizer.apply(to:contentSize:config:)
      │  computes target frame
      │  (min/max/screen clamp, title-bar offset, origin adjustment)
      ▼
NSWindow.setFrame(_:display:)      (animated or instant)
```

---

## Requirements

- macOS 13.0+
- Swift 5.9+
- Xcode 15+

---

## License

MIT © Adham Haitham
