import AppKit
import SwiftUI
import ScreenCaptureKit
import ImageIO

struct CaptureMenu:View {
    @ObservedObject var keys:Keys
    let app:Risca
    var body:some View {
        VStack(alignment:.leading,spacing:13) {
            HStack(spacing:10) {
                Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:40,height:40)
                Text("Risca").font(.system(size:23,weight:.bold,design:.rounded))
                Spacer()
                Button { app.quit() } label: { Image(systemName:"power").frame(width:28,height:28) }.help("Encerrar Risca")
            }
            ForEach(Action.allCases,id:\.self) { a in
                Button { app.capture(a) } label: {
                    HStack(spacing:11) {
                        Image(systemName:a.symbol).font(.system(size:19,weight:.medium)).frame(width:24)
                        Text(a.title).font(.system(size:14,weight:.semibold))
                        Spacer()
                        let shortcuts = keys.active(a)
                        if let first = shortcuts.first {
                            Text(first.label).font(.system(size:14,weight:.bold,design:.rounded)).lineLimit(1).padding(.horizontal,7).padding(.vertical,4).background(.black.opacity(0.12),in:RoundedRectangle(cornerRadius:6))
                            if shortcuts.count > 1 { Text("+\(shortcuts.count-1)").font(.caption) }
                        }
                    }.padding(.horizontal,14).frame(height:50).background(a == .region ? sea : Color.white.opacity(0.09),in:RoundedRectangle(cornerRadius:12)).foregroundStyle(a == .region ? night : .white).contentShape(Rectangle())
                }
            }
            HStack {
                Button("Abrir imagem…",systemImage:"photo") { app.openImage() }
                Spacer()
                Button("Atalhos…",systemImage:"keyboard") { app.settings() }
            }.padding(.vertical,3)
            Divider()
            if !keys.inactive.isEmpty {
                Button("Atalho indisponível. Abrir ajustes",systemImage:"exclamationmark.triangle") { app.settings() }.foregroundStyle(.orange)
            }
            Text("⌘C  Copiar     ⌘S  Salvar     Esc  Cancelar").font(.system(size:12,weight:.medium)).foregroundStyle(.secondary).frame(maxWidth:.infinity)
        }.buttonStyle(.plain).padding(18).frame(width:342).background(LinearGradient(colors:[Color(nsColor:NSColor(rgb:0x233051)),night],startPoint:.topLeading,endPoint:.bottomTrailing)).environment(\.colorScheme,.dark)
    }
}
enum CaptureError: Error { case permission, missing }

@MainActor final class Risca:NSObject,NSApplicationDelegate {
    let status = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
    let menu = NSPopover()
    let keys = Keys.shared
    var shortcutWindow:ShortcutWindow?
    var editor:EditorWindow?
    var toast:NSPanel?
    var busy = false
    var previousApp:NSRunningApplication?
    func rememberApp() {
        if let current = NSWorkspace.shared.frontmostApplication,current.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            previousApp = current
        }
    }
    var screen:NSScreen { NSScreen.screens.first(where:{$0.frame.contains(NSEvent.mouseLocation)}) ?? NSScreen.main ?? NSScreen.screens[0] }
    func applicationDidFinishLaunching(_ notification:Notification) {
        NSApp.setActivationPolicy(.accessory)
        let main = NSMenu()
        let item = NSMenuItem()
        main.addItem(item)
        let edit = NSMenu(title:"Editar")
        for (label,action,key) in [("Recortar","cut:","x"),("Copiar","copy:","c"),("Colar","paste:","v"),("Selecionar tudo","selectAll:","a")] {
            edit.addItem(withTitle:label,action:Selector(action),keyEquivalent:key)
        }
        item.submenu = edit
        NSApp.mainMenu = main
        if let button = status.button {
            button.image = NSImage(systemSymbolName:"pencil.and.outline",accessibilityDescription:"Risca") ?? NSImage(systemSymbolName:"viewfinder",accessibilityDescription:"Risca")
            button.toolTip = "Risca · Capturar e anotar"
            button.target = self
            button.action = #selector(toggle)
        }
        menu.behavior = .transient
        menu.animates = false
        menu.contentViewController = NSHostingController(rootView:CaptureMenu(keys:keys,app:self))
        keys.trigger = { [weak self] action in self?.capture(action) }
        keys.start()
        if !UserDefaults.standard.bool(forKey:"welcomed") {
            UserDefaults.standard.set(true,forKey:"welcomed")
            DispatchQueue.main.async { self.toggle() }
        }
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        if let editor { editor.makeKeyAndOrderFront(nil) }
        else if !menu.isShown { toggle() }
        return true
    }
    @objc func toggle() {
        if let editor { editor.makeKeyAndOrderFront(nil); return }
        if menu.isShown { menu.performClose(nil) }
        else if let button = status.button {
            rememberApp()
            NSApp.activate(ignoringOtherApps:true)
            menu.show(relativeTo:button.bounds,of:button,preferredEdge:.minY)
        }
    }
    func quit() { NSApp.terminate(nil) }
    func settings() {
        menu.performClose(nil)
        if shortcutWindow == nil {
            let w = ShortcutWindow(contentRect:NSRect(x:0,y:0,width:480,height:498),styleMask:[.titled,.closable],backing:.buffered,defer:false)
            w.isReleasedWhenClosed = false
            w.title = "Risca"
            w.appearance = NSAppearance(named:.darkAqua)
            w.contentView = NSHostingView(rootView:KeySettings(keys:keys))
            w.center()
            shortcutWindow = w
        }
        NSApp.activate(ignoringOtherApps:true)
        shortcutWindow?.makeKeyAndOrderFront(nil)
    }
    func message(_ title:String,_ description:String,access:Bool = false) {
        NSApp.activate(ignoringOtherApps:true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = description
        if access {
            alert.addButton(withTitle:"Abrir Ajustes")
            alert.addButton(withTitle:"Agora não")
        }
        if alert.runModal() == .alertFirstButtonReturn,access,let url = URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") { NSWorkspace.shared.open(url) }
    }
    func capture(_ action:Action) {
        guard editor == nil,!busy, NSApp.modalWindow == nil else { return }
        rememberApp()
        let target = screen
        menu.performClose(nil)
        shortcutWindow?.orderOut(nil)
        toast?.orderOut(nil)
        busy = true
        Task {
            defer { busy = false }
            do {
                try await Task.sleep(nanoseconds:160_000_000)
                guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else { throw CaptureError.permission }
                let content = try await SCShareableContent.excludingDesktopWindows(false,onScreenWindowsOnly:true)
                guard let id = target.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
                      let display = content.displays.first(where:{$0.displayID == id.uint32Value}) else { throw CaptureError.missing }
                let filter = SCContentFilter(display:display,excludingWindows:[])
                let config = SCStreamConfiguration()
                config.width = Int(target.frame.width*target.backingScaleFactor)
                config.height = Int(target.frame.height*target.backingScaleFactor)
                config.showsCursor = false
                let shot = try await SCScreenshotManager.captureImage(contentFilter:filter,configuration:config)
                present(shot,screen:target,full:action == .display)
            } catch CaptureError.permission {
                message("Permita a captura de tela","Em Privacidade e Segurança → Gravação de Tela e Áudio do Sistema, ative o Risca. Se o macOS solicitar, encerre e reabra o app. O Risca só captura uma imagem quando você pede.",access:true)
            } catch {
                message("Não foi possível capturar a tela",error.localizedDescription,access:!CGPreflightScreenCaptureAccess())
            }
        }
    }
    func openImage() {
        guard editor == nil,!busy else { return }
        menu.performClose(nil)
        rememberApp()
        keys.suspend()
        defer { if editor == nil { keys.resume() } }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.prompt = "Anotar"
        NSApp.activate(ignoringOtherApps:true)
        guard panel.runModal() == .OK,let url = panel.url else { return }
        guard let source = CGImageSourceCreateWithURL(url as CFURL,nil),
              let info = CGImageSourceCopyPropertiesAtIndex(source,0,nil) as? [CFString:Any],
              let w = info[kCGImagePropertyPixelWidth] as? Int,let h = info[kCGImagePropertyPixelHeight] as? Int,
              let image = CGImageSourceCreateThumbnailAtIndex(source,0,[
                kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceCreateThumbnailWithTransform:true,
                kCGImageSourceThumbnailMaxPixelSize:max(w,h)
              ] as CFDictionary) else {
            message("Imagem indisponível","Escolha outro arquivo de imagem.")
            return
        }
        present(image,screen:screen,full:true,imported:true)
    }
    func present(_ pixels:CGImage,screen:NSScreen,full:Bool,imported:Bool = false) {
        keys.suspend()
        let win = EditorWindow(contentRect:screen.frame,styleMask:.borderless,backing:.buffered,defer:false)
        win.isReleasedWhenClosed = false
        win.level = .screenSaver
        win.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        win.backgroundColor = navy
        win.setFrame(screen.frame,display:false)
        let bounds = CGRect(origin:.zero,size:screen.frame.size)
        var space = bounds
        if imported {
            let factor = min((bounds.width-60)/CGFloat(pixels.width),(bounds.height-172)/CGFloat(pixels.height),1.0)
            let width = CGFloat(pixels.width)*factor, height = CGFloat(pixels.height)*factor
            space = CGRect(x:(bounds.width-width)/2,y:(bounds.height-height)/2,width:width,height:height)
        }
        let canvas = Canvas(frame:bounds,picture:Picture(pixels:pixels,frame:space),full:full)
        canvas.onFinish = { [weak self] message in
            self?.editor?.orderOut(nil)
            self?.editor = nil
            self?.keys.resume()
            if let previous = self?.previousApp, !previous.isTerminated { previous.activate(options:[]) }
            self?.previousApp = nil
            if let message { self?.feedback(message,on:screen) }
        }
        editor = win
        win.contentView = canvas
        NSApp.activate(ignoringOtherApps:true)
        win.makeKeyAndOrderFront(nil)
        win.makeFirstResponder(canvas)
    }
    func feedback(_ text:String,on screen:NSScreen) {
        let panel = NSPanel(contentRect:CGRect(x:screen.frame.midX-100,y:screen.visibleFrame.minY+60,width:200,height:44),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.contentView = NSHostingView(rootView:Label(text,systemImage:"checkmark.circle.fill").font(.headline).foregroundStyle(sea).frame(width:200,height:44).background(night,in:Capsule()))
        panel.orderFrontRegardless()
        toast = panel
        DispatchQueue.main.asyncAfter(deadline:.now()+1.25) { [weak self,weak panel] in
            panel?.orderOut(nil)
            if self?.toast === panel { self?.toast = nil }
        }
    }
}

#if !TESTS
@main struct Main {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = Risca()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}
#endif
