import AppKit
import SwiftUI

@main
struct SwitchboardApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel()

    var body: some Scene {
        Window("Switchboard", id: "main") {
            ContentView(model: model)
                .frame(minWidth: 880, minHeight: 540)
                .task { await model.refresh() }
        }
        .defaultSize(width: 1060, height: 700)
        .commands { SwitchboardCommands(model: model) }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
