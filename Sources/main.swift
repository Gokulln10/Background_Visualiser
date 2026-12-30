import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation {
    let player = Player()
    var window: NSWindow!
    private var monitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            let url = Bundle.main.url(forResource: "Visuals", withExtension: "metal")!
            let pipeline = try ScenePipeline(url: url)
            let root = Controls(player: player, pipeline: pipeline)
            window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1080, height: 675),
                              styleMask: [.titled,.closable,.resizable,.miniaturizable,.fullSizeContentView],
                              backing: .buffered, defer: false)
            window.title = "Overtone"
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.titlebarSeparatorStyle = .none
            window.appearance = NSAppearance(named: .darkAqua)
            window.contentMinSize = NSSize(width: 600, height: 414)
            window.backgroundColor = .black
            window.collectionBehavior = [.fullScreenPrimary]
            window.acceptsMouseMovedEvents = true
            window.delegate = self
            player.window = window
            let host = NSHostingView(rootView: root)
            host.sizingOptions = []
            window.contentView = host
            window.center()
            window.setFrameAutosaveName("Overtone")
            menu()
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved,.leftMouseDown,.keyDown]) {
                [weak self] event in
                guard let self, event.window === self.window else { return event }
                self.player.interact()
                if event.type == .keyDown && self.handle(event) { return nil }
                return event
            }
            window.makeKeyAndOrderFront(nil)
            player.interact()
            NSApp.activate(ignoringOtherApps: true)
        } catch {
            NSAlert(error: error).runModal()
            NSApp.terminate(nil)
        }
    }

    private func handle(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command,.control,.option]).isEmpty else { return false }
        switch event.keyCode {
        case 123: player.advance(-1)
        case 124: player.advance(1)
        case 53:
            if player.panel != nil { player.panel = nil }
            else if player.notice != nil { player.notice = nil }
            else if player.fullScreen { window.toggleFullScreen(nil) }
            else { return false }
        default:
            let key = event.charactersIgnoringModifiers?.lowercased() ?? ""
            if let scene = SceneStyle.allCases.first(where: { $0.shortcut == key }) { player.select(scene) }
            else if key == " " { if !event.isARepeat { player.togglePlayback() } }
            else if key == "p" { if !event.isARepeat { player.preview() } }
            else if key == "f" { if !event.isARepeat { window.toggleFullScreen(nil) } }
            else { return false }
        }
        return true
    }

    private func menu() {
        let main = NSMenu()
        let app = NSMenu()
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = app
        app.addItem(withTitle: "About Overtone", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        app.addItem(.separator())
        app.addItem(withTitle: "Hide Overtone", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Quit Overtone", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let view = NSMenu(title: "View")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = view
        for (title, options) in [("Reactive", SceneStyle.reactive), ("Ambient", SceneStyle.ambient)] {
            view.addItem(.sectionHeader(title: title))
            for scene in options {
                let item = view.addItem(withTitle: scene.name, action: #selector(selectScene(_:)), keyEquivalent: scene.shortcut)
                // Use the plain letter for variants; leave Command-W and Command-M to the window.
                if scene.artwork != scene { item.keyEquivalentModifierMask = [] }
                item.target = self
                item.tag = scene.id
            }
        }
        view.addItem(.separator())
        let full = view.addItem(withTitle: "Toggle Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        full.keyEquivalentModifierMask = [.control,.command]
        view.addItem(withTitle: "Minimise", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        view.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let audio = NSMenu(title: "Audio")
        main.addItem(withTitle: "", action: nil, keyEquivalent: "").submenu = audio
        audio.addItem(withTitle: "Check System Audio", action: #selector(testAudio), keyEquivalent: "t").target = self
        NSApp.mainMenu = main
    }

    @objc func selectScene(_ sender: NSMenuItem) { player.select(SceneStyle(rawValue: sender.tag)!) }
    @objc func testAudio() { player.checkAudio() }
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        item.action != #selector(testAudio) || !player.scene.isAmbient
    }

    func windowDidEnterFullScreen(_ notification: Notification) { player.fullScreen = true; player.interact() }
    func windowDidExitFullScreen(_ notification: Notification) { player.fullScreen = false; player.interact() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { player.stop() }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.regular)
application.run()
