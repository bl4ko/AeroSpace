import AppKit
import Common

/// After a WindowServer crash macOS can log back in with a broken Accessibility session: every app answers
/// AXWindows/AXFocusedWindow with its own application element, so AeroSpace sees no windows and restored windows stay
/// parked off-screen. Only a reboot fixes it, so say so instead of failing silently
@MainActor func warnIfAccessibilityIsBroken() {
    Task.startUnstructured { @MainActor in
        for _ in 0 ..< 12 { // Right after login apps may have no windows yet
            let pids = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.map(\.processIdentifier)
            switch await Task.detached { axAnswersAppAsWindow(pids) }.value {
                case true?:
                    MessageModel.shared.message = Message(
                        description: "macOS Accessibility is broken",
                        body: """
                            Apps answer Accessibility window queries with the app itself, so AeroSpace can't see any \
                            window. This happens after a WindowServer crash. Restart the Mac to fix it.
                            """,
                        containsWarnings: false,
                    )
                    return
                case false?: return
                case nil: try? await Task.sleep(for: .seconds(10))
            }
        }
    }
}

/// nil: no app has a focused window to judge by
private func axAnswersAppAsWindow(_ pids: [pid_t]) -> Bool? {
    for pid in pids {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 1)
        var window: AnyObject?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &window) == .success, let window else { continue }
        return CFEqual(window, app)
    }
    return nil
}
