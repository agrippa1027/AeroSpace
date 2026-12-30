@testable import AppBundle
import AppKit
import Common
import Testing

@MainActor
@Suite(.serializedGlobally)
struct MonitorGeometryTest {
    private struct Display: MonitorInfo {
        let name = "Built-in Retina Display"
        var monitorAppKitNsScreenScreensId = 1
        var isMain: Bool { monitorAppKitNsScreenScreensId == 1 }
        var rect = Rect(topLeftX: 0, topLeftY: 0, width: 1440, height: 900)
        let visibleRect: Rect
        var width: CGFloat { rect.width }
        var height: CGFloat { rect.height }
    }

    @Test func sameOriginDisplayChangesRetileWithoutMovingWorkspaces() async throws {
        setUpWorkspacesForTests()
        config.gaps.outer = .init(left: 10, bottom: 10, top: 5, right: 10)
        let workspace = globalFocus.workspace
        let background = Workspace.getOrCreate(byName: name)
        let monitor = mainMonitorInfo.toMonitorOrRearrangeMonitors()
        let tile = TestWindow.new(id: 1, parent: workspace.rootTilingContainer)
        defer { refreshMonitors(globalUnsortedMonitorInfos) }

        try await workspace.layoutWorkspace()
        let before = try await tile.getAxRect(.nonCancellable)
        #expect(before?.width == 1900)

        let builtIn = Display(visibleRect: Rect(topLeftX: 0, topLeftY: 30, width: 1440, height: 870))
        refreshMonitors([builtIn])
        try await workspace.layoutWorkspace()
        let after = try await tile.getAxRect(.nonCancellable)
        #expect(after?.topLeftCorner == Point(x: 10, y: 35))
        #expect(after?.size == CGSize(width: 1420, height: 854))
        #expect(background.workspaceMonitorInfo.visibleRect.bottomRightCorner == Point(x: 1440, y: 900))
        #expect(workspace.workspaceMonitorInfo.name == builtIn.name)
        #expect(Monitor.all.first === monitor)
        #expect(builtIn.visibleWorkspace === workspace)

        // Same display and frame, only the available area changes.
        let dock = Display(visibleRect: Rect(topLeftX: 0, topLeftY: 30, width: 1440, height: 810))
        refreshMonitors([dock])
        try await workspace.layoutWorkspace()
        let adjusted = try await tile.getAxRect(.nonCancellable)
        #expect(adjusted?.height == 794)
        #expect(background.workspaceMonitorInfo.visibleRect.maxY == 840)
        #expect(dock.visibleWorkspace === workspace)
    }

    @Test func displayTransitionKeepsWorkspaceAndHandlesDisconnectedScreen() {
        setUpWorkspacesForTests()
        defer { refreshMonitors(globalUnsortedMonitorInfos) }
        let workspace = globalFocus.workspace
        let main = mainMonitorInfo.toMonitorOrRearrangeMonitors()
        let frame = Rect(topLeftX: 1920, topLeftY: 0, width: 1440, height: 900)
        let other = Display(monitorAppKitNsScreenScreensId: 2, rect: frame, visibleRect: frame)
        refreshMonitors([mainMonitorInfo, other])
        #expect(Monitor.all.count == 2)
        #expect(other.toMonitorOrRearrangeMonitors() !== main)

        refreshMonitors([])
        #expect(Monitor.all.count == 2)
        refreshMonitors([mainMonitorInfo])
        #expect(Monitor.all.count == 1)
        #expect(other.toMonitorOrRearrangeMonitors() === main)
        #expect(mainMonitorInfo.visibleWorkspace === workspace)
    }
}
