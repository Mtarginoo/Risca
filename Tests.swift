import SwiftUI
import AppKit
import Carbon.HIToolbox

@main struct Tests {
    @MainActor static func snapshot(_ view:NSView,_ name:String) throws {
        view.layoutSubtreeIfNeeded()
        let rep = view.bitmapImageRepForCachingDisplay(in:view.bounds)!
        view.cacheDisplay(in:view.bounds,to:rep)
        try rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/\(name).png"))
    }
    @MainActor static func main() throws {
        let app = NSApplication.shared
        app.applicationIconImage = NSImage(contentsOfFile:"build/AppIcon.iconset/icon_128x128.png")!
        let suite = "local.risca.tests.\(UUID().uuidString)"
        let prefs = UserDefaults(suiteName:suite)!
        defer { prefs.removePersistentDomain(forName:suite) }
        let k = Keys(prefs:prefs)
        func press(_ code:UInt16,_ flag:NSEvent.ModifierFlags=[]) -> NSEvent {
            NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:flag,timestamp:0,windowNumber:0,context:nil,characters:"",charactersIgnoringModifiers:"",isARepeat:false,keyCode:code)!
        }
        k.recording = .region
        k.record(press(80))
        precondition(k.list.count == 2 && k.list.last!.label(k.language) == "F19")
        k.recording = .display
        k.record(press(80))
        precondition(!k.warning.isEmpty && k.list.count == 2)
        k.record(press(90,[.option,.control]))
        precondition(k.list.count == 3 && k.list.last!.label(k.language) == "⌃⌥F20")
        precondition(Keys(prefs:prefs).list == k.list)
        k.recording = .region
        k.record(press(53))
        precondition(k.recording == nil)
        precondition(k.language == .english)
        let original = k.list
        let oldSpace = BindingKey(action:.region,code:49,flags:0,key:"Espaço")
        let risca = Risca()
        for (lang,area,space) in [(Language.english,"Select area","Space"),(.spanish,"Seleccionar área","Espacio"),(.brazilianPortuguese,"Selecionar área","Espaço")] {
            k.language = lang
            let reloaded = Keys(prefs:prefs)
            precondition(reloaded.language == lang && reloaded.list == original)
            precondition(lang(.region) == area && oldSpace.label(lang) == space)
            for message in Message.allCases { precondition(!lang(message).isEmpty) }
            let settings = NSHostingView(rootView:KeySettings(keys:k))
            settings.frame = CGRect(x:0,y:0,width:500,height:570)
            try snapshot(settings,"shortcuts-\(lang.rawValue)")
            let menu = NSHostingView(rootView:CaptureMenu(keys:k,app:risca))
            menu.frame = CGRect(origin:.zero,size:menu.fittingSize)
            try snapshot(menu,"quick-\(lang.rawValue)")
        }
        prefs.set("unsupported",forKey:Language.preference)
        precondition(Keys(prefs:prefs).language == .english)
        k.language = .english
        print("Languages: English default, persistence, fallback and shortcut preservation OK")
        k.suspend()
        k.resume()
        precondition(!k.inactive.contains(k.list[1].id))
        for key in k.list { k.remove(key) }
        precondition(Keys(prefs:prefs).list.isEmpty)
        print("Hotkeys: global registration, duplicates, cancellation, persistence and removal OK")
        let ctx = CGContext(data:nil,width:2000,height:1280,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fill(CGRect(x:0,y:0,width:2000,height:1280))
        ctx.setFillColor(NSColor(rgb:0xdfefff).cgColor)
        ctx.fill(CGRect(x:0,y:640,width:2000,height:640))
        let image = ctx.makeImage()!
        let frame = CGRect(x:0,y:0,width:1000,height:640)
        let picture = Picture(pixels:image,frame:frame)
        let canvas = Canvas(frame:frame,picture:picture,full:false,language:.english)
        canvas.selection = CGRect(x:140,y:130,width:720,height:372)
        canvas.refresh()
        canvas.append(Mark(tool:.text,points:[CGPoint(x:220,y:350)],ink:navy,width:7,text:"Review this detail"))
        canvas.append(Mark(tool:.marker,points:[CGPoint(x:393,y:350),CGPoint(x:556,y:390)],ink:inks[2],width:4))
        canvas.append(Mark(tool:.box,points:[CGPoint(x:246,y:199),CGPoint(x:450,y:279)],ink:inks[4],width:4))
        canvas.append(Mark(tool:.arrow,points:[CGPoint(x:660,y:315),CGPoint(x:475,y:240)],ink:inks[0],width:5))
        canvas.append(Mark(tool:.cover,points:[CGPoint(x:315,y:218),CGPoint(x:400,y:256)],ink:inks[7],width:4))
        canvas.undoMark()
        precondition(canvas.marks.count == 4)
        canvas.redoMark()
        precondition(canvas.marks.count == 5)
        try snapshot(canvas,"editor")
        print("Toolbar",canvas.bar.frame)
        let result = picture.render(canvas.selection,marks:canvas.marks)!
        precondition(result.width == 1440 && result.height == 744)
        let isolated = NSPasteboard.withUniqueName()
        defer { isolated.releaseGlobally() }
        precondition(canvas.write(result,png:PictureFormat.png.encode(result)!,to:isolated))
        precondition(isolated.data(forType:.png) != nil && isolated.data(forType:.tiff) != nil)
        print("Isolated clipboard OK")
        let rep = NSBitmapImageRep(cgImage:result)
        precondition(rep.colorAt(x:400,y:530)!.usingColorSpace(.sRGB)!.redComponent < 0.01)
        precondition(rep.colorAt(x:30,y:20)!.usingColorSpace(.sRGB)!.redComponent < 0.95)
        for f in PictureFormat.allCases {
            let data = f.encode(result)!
            let decoded = NSBitmapImageRep(data:data)!
            precondition(decoded.pixelsWide == 1440 && decoded.pixelsHigh == 744)
            try data.write(to:URL(fileURLWithPath:"build/result.\(f.ext)"))
        }
        print("Retina crop, orientation, black cover, undo, redo, PNG, JPEG and TIFF OK")
    }
}
