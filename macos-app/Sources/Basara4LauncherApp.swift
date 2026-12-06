import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var engine: LauncherEngine?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let engine else { return .terminateNow }
        engine.saveConfiguration()
        if engine.isRunning {
            let t = engine.l10n
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = t.alertQuitRunningTitle
            alert.informativeText = t.alertQuitRunningMsg
            alert.addButton(withTitle: t.alertStopAndQuit)
            alert.addButton(withTitle: t.cancelButton)
            if alert.runModal() == .alertFirstButtonReturn {
                engine.forceTerminateIfRunning()
                return .terminateNow
            }
            return .terminateCancel
        }
        return .terminateNow
    }
}

@main
struct Basara4LauncherApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var engine = LauncherEngine()

    var body: some Scene {
        WindowGroup {
            ContentView(engine: engine)
                .frame(minWidth: 1020, idealWidth: 1120, minHeight: 680, idealHeight: 740)
                .onAppear {
                    appDelegate.engine = engine
                    engine.updateWindowTitle()
                }
        }
        .defaultSize(width: 1120, height: 740)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu(engine.l10n.languageLabel) {
                ForEach(AppLanguage.allCases) { lang in
                    Button {
                        engine.language = lang
                    } label: {
                        HStack {
                            Text(lang.displayName)
                            if engine.language == lang {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }
        }
    }
}
