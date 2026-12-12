@testable import AppBundle
import Common
import XCTest

@MainActor
final class AccordionHideTest: XCTestCase {
    override func setUp() async throws { setUpWorkspacesForTests() }

    func testZeroPaddingShowsOnlyTheActiveChild() async throws {
        config.accordionPadding = 0
        let workspace = Workspace.get(byName: name)
        let root = workspace.rootTilingContainer
        root.layout = .accordion
        let w1 = TestWindow.new(id: 1, parent: root)
        let split = TilingContainer.newVTiles(parent: root, adaptiveWeight: 1)
        let w2 = TestWindow.new(id: 2, parent: split)
        let w3 = TestWindow.new(id: 3, parent: split)
        assertTrue(w2.focusWindow())

        try await workspace.layoutWorkspace()

        assertNil(w1.lastAppliedLayoutPhysicalRect)
        assertNotNil(w2.lastAppliedLayoutPhysicalRect)
        assertNotNil(w3.lastAppliedLayoutPhysicalRect)
    }

    func testPaddingKeepsEveryChildLaidOut() async throws {
        let workspace = Workspace.get(byName: name)
        let root = workspace.rootTilingContainer
        root.layout = .accordion
        let w1 = TestWindow.new(id: 1, parent: root)
        let w2 = TestWindow.new(id: 2, parent: root)
        assertTrue(w2.focusWindow())

        try await workspace.layoutWorkspace()

        assertNotNil(w1.lastAppliedLayoutPhysicalRect)
        assertNotNil(w2.lastAppliedLayoutPhysicalRect)
    }
}
