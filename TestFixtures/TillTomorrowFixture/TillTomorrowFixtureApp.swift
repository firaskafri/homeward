import AppKit
import Foundation
import SwiftUI

@main
struct TillTomorrowFixtureApp: App {
    @NSApplicationDelegateAdaptor(FixtureDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            VStack(spacing: 12) {
                Image(systemName: "testtube.2")
                    .font(.largeTitle)
                Text("Till Tomorrow Fixture")
                    .font(.title2)
                Text(appDelegate.mode.description)
                    .foregroundStyle(.secondary)
            }
            .padding(32)
            .frame(minWidth: 320, minHeight: 180)
        }
    }
}

@MainActor
final class FixtureDelegate: NSObject, NSApplicationDelegate {
    enum Mode: String {
        case immediate
        case delayed
        case refuse

        var description: String {
            switch self {
            case .immediate:
                "Quits immediately"
            case .delayed:
                "Quits after a short delay"
            case .refuse:
                "Rejects normal quit"
            }
        }
    }

    let mode = Mode(
        rawValue: ProcessInfo.processInfo.environment[
            "TILL_TOMORROW_FIXTURE_MODE"
        ] ?? ""
    ) ?? .refuse
    let delay = TimeInterval(
        ProcessInfo.processInfo.environment["TILL_TOMORROW_FIXTURE_DELAY"] ?? ""
    ) ?? 2
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        switch mode {
        case .immediate:
            return .terminateNow
        case .refuse:
            return .terminateCancel
        case .delayed:
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(delay))
                sender.reply(toApplicationShouldTerminate: true)
            }
            return .terminateLater
        }
    }
}
