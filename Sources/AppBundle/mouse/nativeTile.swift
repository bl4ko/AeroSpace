import AppKit
import Common

/// macOS window tiling (green button, Window > Move & Resize, fn-ctrl-arrows) moved a tiled window to half the screen.
/// Give the window that half in the tree instead of snapping it back, which makes macOS and AeroSpace fight
@MainActor
func adoptNativeTile(_ window: Window, _ notif: String, _ token: RunSessionGuard) async throws -> Bool {
    guard let workspace = window.nodeWorkspace,
          workspace.fullscreenHolder == nil, // Fullscreen only ends via the fullscreen command
          window.parent is TilingContainer,
          !window.isHiddenInCorner,
          let lastApplied = window.lastAppliedLayoutPhysicalRect,
          let rect = try await window.getAxRect(.cancellable),
          !rect.isNear(lastApplied, tolerance: 2), // Our own layout can land on a half when gaps are 0
          let half = nativeTileHalf(rect, in: workspace.workspaceMonitor.visibleRect)
    else { return false }
    try await runLightSession(.ax(notif), token) { moveToHalf(window, half, workspace) }
    return true
}

func nativeTileHalf(_ rect: Rect, in v: Rect) -> CardinalDirection? {
    let (w, h) = (v.width / 2, v.height / 2)
    let halves: [(CardinalDirection, Rect)] = [
        (.left, Rect(topLeftX: v.minX, topLeftY: v.minY, width: w, height: v.height)),
        (.right, Rect(topLeftX: v.minX + w, topLeftY: v.minY, width: w, height: v.height)),
        (.up, Rect(topLeftX: v.minX, topLeftY: v.minY, width: v.width, height: h)),
        (.down, Rect(topLeftX: v.minX, topLeftY: v.minY + h, width: v.width, height: h)),
    ]
    return halves.first { rect.isNear($0.1, tolerance: 10) }?.0
}

/// Window takes `half` of the workspace, everything else stacks in the other half
@MainActor
func moveToHalf(_ window: Window, _ half: CardinalDirection, _ workspace: Workspace) {
    var root = workspace.rootTilingContainer
    if root.allLeafWindowsRecursive.count < 2 { return }
    let inPlace = window.parent == root && root.children.count == 2 && root.layout == .tiles &&
        root.orientation == half.orientation && window.ownIndex == half.insertionOffset
    if !inPlace { // Same restructure as `move` past the workspace edge
        root.unbindFromParent()
        let newRoot = TilingContainer(parent: workspace, adaptiveWeight: WEIGHT_AUTO, half.orientation, .tiles, index: 0)
        root.bind(to: newRoot, adaptiveWeight: WEIGHT_AUTO, index: 0)
        window.bind(to: newRoot, adaptiveWeight: WEIGHT_AUTO, index: half.insertionOffset)
        root = newRoot
    }
    // Side by side the others rarely fit their minimum sizes into half a laptop screen
    (root.children[1 - half.insertionOffset] as? TilingContainer)?.changeOrientation(half.orientation.opposite)
    let weight = root.children.sumOfDouble { $0.getWeight(half.orientation) } / 2
    for child in root.children {
        child.setWeight(half.orientation, weight)
    }
}

extension Rect {
    fileprivate func isNear(_ other: Rect, tolerance: CGFloat) -> Bool {
        abs(minX - other.minX) <= tolerance && abs(minY - other.minY) <= tolerance &&
            abs(width - other.width) <= tolerance && abs(height - other.height) <= tolerance
    }
}
