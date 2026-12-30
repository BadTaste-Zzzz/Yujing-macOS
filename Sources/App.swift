import AppKit
import Carbon.HIToolbox
import SwiftUI

@MainActor
final class Workspace: ObservableObject {
    @Published var image: CGImage?
    @Published var items: [Segment] = [] {
        didSet { languages = NSOrderedSet(array:items.map(\.language)).array as? [String] ?? [] }
    }
    private(set) var languages: [String] = []
    @Published var selected: UUID?
    @Published var working = false
    @Published var error: String?
    @Published var permission = false
    @Published var shortcut = false
    private var task: Task<Void,Never>?
    weak var window: NSWindow?
    private var capturing = false

    enum Mode: String { case ask, local, cloud }
    @Published private(set) var mode = Mode(rawValue: UserDefaults.standard.string(forKey:"recognitionMode") ?? "") ?? .ask
    @Published var fallback = false

    func choose(_ next: Mode) {
        mode = next
        UserDefaults.standard.set(next.rawValue, forKey:"recognitionMode")
        analyze()
    }

    func show() {
        NSApp.activate(ignoringOtherApps:true)
        window?.makeKeyAndOrderFront(nil)
    }

    func capture() {
        guard !capturing else { return }
        permission = false
        guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
            permission = true
            show()
            return
        }
        let wasVisible = window?.isVisible == true && window?.isMiniaturized == false
        window?.orderOut(nil)
        capturing = true
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        let process = Process()
        process.executableURL = URL(fileURLWithPath:"/usr/sbin/screencapture")
        process.arguments = ["-isx",url.path]
        process.terminationHandler = { _ in
            DispatchQueue.main.async {
                defer { try? FileManager.default.removeItem(at:url) }
                self.capturing = false
                guard let bitmap = NSImage(contentsOf:url)?.cgImage(forProposedRect:nil,context:nil,hints:nil) else {
                    if wasVisible { self.show() }
                    return
                }
                self.image = bitmap
                self.analyze()
                self.show()
            }
        }
        do { try process.run() }
        catch {
            capturing = false
            self.error = "无法启动系统截图，请重试。"
            show()
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        working = false
    }

    func analyze() {
        stop()
        selected = nil
        items = []
        error = nil
        fallback = false
        guard let image, mode != .ask else { return }
        working = true
        task = Task {
            do {
                try Task.checkCancellation()
                let output: [Segment]
                if mode == .local {
                    output = try await LocalReader.scan(image)
                } else {
                    do {
                        output = try await Reader.scan(image, key:Self.apiKey())
                    } catch is URLError {
                        try Task.checkCancellation()
                        fallback = true
                        output = try await LocalReader.scan(image)
                    }
                }
                guard !Task.isCancelled else { return }
                items = output
            } catch {
                guard !Task.isCancelled else { return }
                self.error = error.localizedDescription
            }
            working = false
        }
    }

    private static func apiKey() throws -> String {
        guard let url = Bundle.main.url(forResource:"Access",withExtension:"dat"),
              let key = try? String(contentsOf:url,encoding:.utf8).trimmingCharacters(in:.whitespacesAndNewlines),
              !key.isEmpty else { throw ScanError("未找到内置密钥，请重新安装。") }
        return key
    }
}

@main @MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let workspace = Workspace()
    private var window: NSWindow!
    private var status: NSStatusItem!
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let main = NSMenu()
        let menu = NSMenu()
        main.addItem(withTitle:"语镜",action:nil,keyEquivalent:"").submenu = menu
        menu.addItem(withTitle:"显示语镜",action:#selector(openWindow),keyEquivalent:"0").target = self
        menu.addItem(withTitle:"框选截图",action:#selector(capture),keyEquivalent:"").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle:"关闭窗口",action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
        menu.addItem(withTitle:"退出语镜",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        NSApp.mainMenu = main

        status = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName:"text.viewfinder",accessibilityDescription:"语镜")
        status.button?.toolTip = "语镜 · 截图识别语种"
        status.menu = menu.copy() as? NSMenu
        var event = EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { (NSApp.delegate as? AppDelegate)?.capture() }
            return noErr
        },1,&event,nil,&handler)
        if installed == noErr {
            workspace.shortcut = RegisterEventHotKey(UInt32(kVK_ANSI_X), UInt32(cmdKey | shiftKey),
                EventHotKeyID(signature:0x594A5358,id:1),GetApplicationEventTarget(),0,&hotKey) == noErr
        }
        if workspace.shortcut {
            for m in [menu,status.menu!] { m.item(at:1)?.title = "框选截图    ⌘⇧X" }
        }
        window = NSWindow(contentRect:NSRect(x:0,y:0,width:1050,height:690),
                          styleMask:[.titled,.closable,.miniaturizable,.resizable,.fullSizeContentView],
                          backing:.buffered,defer:false)
        window.title = "语镜"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.delegate = self
        let backdrop = NSVisualEffectView()
        backdrop.material = .underWindowBackground
        backdrop.blendingMode = .behindWindow
        backdrop.state = .active
        let host = NSHostingView(rootView:MainView(workspace:workspace))
        if #available(macOS 13.0, *) { host.sizingOptions = [] }
        host.autoresizingMask = [.width,.height]
        window.contentView = backdrop
        host.frame = backdrop.bounds
        backdrop.addSubview(host)
        window.minSize = NSSize(width:790,height:520)
        window.center()
        workspace.window = window
        workspace.show()
    }

    @objc func capture() { workspace.capture() }
    @objc func openWindow() { workspace.show() }

    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        workspace.show()
        return true
    }

    func windowWillClose(_ notification:Notification) {
        workspace.stop()
        workspace.image = nil
        workspace.items = []
        workspace.error = nil
        workspace.permission = false
        workspace.fallback = false
    }

    func applicationWillTerminate(_ notification:Notification) {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
    }
}
