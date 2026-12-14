import AppKit
import SwiftUI

@MainActor
enum TillTomorrowPanelFactory {
    static func make(
        title: String,
        size: NSSize,
        minimumSize: NSSize? = nil,
        resizable: Bool = false,
        floatsAcrossSpaces: Bool = false
    ) -> NSPanel {
        var style: NSWindow.StyleMask = [.titled, .closable, .utilityWindow]
        if resizable {
            style.insert(.resizable)
        }
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: style,
            backing: .buffered,
            defer: false
        )
        panel.title = title
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
        panel.animationBehavior =
            NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
                ? .none
                : .utilityWindow
        panel.tabbingMode = .disallowed
        panel.isRestorable = false
        if let minimumSize {
            panel.contentMinSize = minimumSize
        }
        if floatsAcrossSpaces {
            panel.level = .floating
            panel.hidesOnDeactivate = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        }
        return panel
    }
}

extension NSWindow {
    var isVisibleAndUnoccluded: Bool {
        isVisible && occlusionState.contains(.visible)
    }
}

@MainActor
class TillTomorrowInvokedPanelController: NSWindowController, NSWindowDelegate {
    private weak var previousApplication: NSRunningApplication?

    func showInvoked() {
        guard let window else {
            return
        }
        if !window.isVisible {
            previousApplication = NSWorkspace.shared.frontmostApplication
        }
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        previousApplication?.activate(options: [.activateAllWindows])
        previousApplication = nil
    }

    func closeWithoutRestoringFocus() {
        previousApplication = nil
        close()
    }
}

struct TillTomorrowPanelHeader: View {
    let title: String
    let message: String
    let systemImage: String
    let tone: TillTomorrowTone

    var body: some View {
        HStack(alignment: .top, spacing: TillTomorrowSpacing.medium) {
            TillTomorrowIconTile(systemImage: systemImage, tone: tone, size: 40)

            VStack(alignment: .leading, spacing: TillTomorrowSpacing.xSmall) {
                Text(title)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
