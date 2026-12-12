@testable import AppBundle
import Common
import XCTest

@MainActor
final class NativeTileTest: XCTestCase {
    override func setUp() async throws { setUpWorkspacesForTests() }

    func testNativeTileHalf() {
        let visible = Rect(topLeftX: 0, topLeftY: 33, width: 1728, height: 1084)
        assertEquals(nativeTileHalf(Rect(topLeftX: 0, topLeftY: 33, width: 865, height: 1084), in: visible), .left) // Mail rounds its width
        assertEquals(nativeTileHalf(Rect(topLeftX: 864, topLeftY: 33, width: 864, height: 1084), in: visible), .right)
        assertEquals(nativeTileHalf(Rect(topLeftX: 0, topLeftY: 575, width: 1728, height: 542), in: visible), .down)
        assertNil(nativeTileHalf(Rect(topLeftX: 10, topLeftY: 73, width: 1708, height: 1003), in: visible))
        assertNil(nativeTileHalf(Rect(topLeftX: 0, topLeftY: 33, width: 864, height: 542), in: visible)) // Quarter
    }

    func testStackedWindowTakesLeftHalf() {
        let workspace = Workspace.get(byName: name)
        let root = workspace.rootTilingContainer
        root.layout = .accordion
        root.changeOrientation(.v)
        TestWindow.new(id: 1, parent: root)
        let mail = TestWindow.new(id: 2, parent: root)
        TestWindow.new(id: 3, parent: root)

        moveToHalf(mail, .left, workspace)
        workspace.normalizeContainers()

        assertEquals(workspace.layoutDescription, .workspace([
            .h_tiles([.window(2), .v_accordion([.window(1), .window(3)])]),
        ]))
        let newRoot = workspace.rootTilingContainer
        assertEquals(newRoot.children[0].getWeight(.h), newRoot.children[1].getWeight(.h))
    }

    func testOthersStackAcrossTheSplit() {
        let workspace = Workspace.get(byName: name)
        let root = workspace.rootTilingContainer
        TestWindow.new(id: 1, parent: root)
        let w2 = TestWindow.new(id: 2, parent: root)
        TestWindow.new(id: 3, parent: root)

        moveToHalf(w2, .left, workspace)
        workspace.normalizeContainers()

        assertEquals(workspace.layoutDescription, .workspace([
            .h_tiles([.window(2), .v_tiles([.window(1), .window(3)])]),
        ]))
    }

    func testRepeatedHalfKeepsTreeAndEvensWeights() {
        let workspace = Workspace.get(byName: name)
        let root = workspace.rootTilingContainer
        TestWindow.new(id: 1, parent: root, adaptiveWeight: 3)
        let w2 = TestWindow.new(id: 2, parent: root, adaptiveWeight: 1)

        moveToHalf(w2, .right, workspace)
        workspace.normalizeContainers()

        assertEquals(workspace.layoutDescription, .workspace([.h_tiles([.window(1), .window(2)])]))
        assertEquals(root.children[0].getWeight(.h), root.children[1].getWeight(.h))
    }

    func testSingleWindowIsLeftAlone() {
        let workspace = Workspace.get(byName: name)
        let w1 = TestWindow.new(id: 1, parent: workspace.rootTilingContainer)

        moveToHalf(w1, .left, workspace)

        assertEquals(workspace.layoutDescription, .workspace([.h_tiles([.window(1)])]))
    }
}
