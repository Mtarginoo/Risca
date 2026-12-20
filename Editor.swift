import AppKit

final class EditorWindow:NSWindow {
    override var canBecomeKey:Bool { true }
    override var canBecomeMain:Bool { true }
}

@MainActor final class Canvas:NSView, NSTextFieldDelegate {
    let picture:Picture
    var selection:CGRect
    var marks = [Mark]()
    var redoStack = [Mark]()
    var draft:Mark?
    var field:NSTextField?
    var tool = Tool.arrow
    var ink = 0
    var thickness:CGFloat = 4
    var anchor = CGPoint.zero
    var moveOrigin:CGRect?
    var resizing = false
    var initial = CGRect.zero
    var above = false
    var onFinish: (String?) -> Void = { _ in }
    let bar = NSStackView()
    var buttons = [NSButton]()
    let colorButton = NSButton()
    let sizeButton = NSButton()
    let undoButton = NSButton()
    let redoButton = NSButton()
    var format:PictureFormat { PictureFormat(rawValue:UserDefaults.standard.integer(forKey:"format")) ?? .png }
    override var acceptsFirstResponder:Bool { true }
    override func acceptsFirstMouse(for event:NSEvent?) -> Bool { true }
    init(frame:CGRect,picture:Picture,full:Bool) {
        self.picture = picture
        selection = full ? picture.frame : .zero
        super.init(frame:frame)
        wantsLayer = true
        bar.orientation = .horizontal
        bar.alignment = .centerY
        bar.spacing = 3
        bar.edgeInsets = NSEdgeInsets(top:7,left:8,bottom:7,right:8)
        bar.wantsLayer = true
        bar.layer?.backgroundColor = navy.cgColor
        bar.layer?.cornerRadius = 14
        bar.layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
        bar.layer?.borderWidth = 1
        bar.appearance = NSAppearance(named:.darkAqua)
        addSubview(bar)
        for t in Tool.allCases {
            let b = NSButton()
            b.tag = t.rawValue
            setup(b,t.symbol,"\(t.title) (\(t.key.uppercased()))",#selector(selectTool))
            buttons.append(b)
        }
        divider()
        setup(colorButton,"circle.fill","Cor",#selector(palette))
        setup(sizeButton,"lineweight","Espessura e tamanho do texto",#selector(weights))
        divider()
        setup(undoButton,"arrow.uturn.backward","Desfazer (⌘Z)",#selector(undoMark))
        setup(redoButton,"arrow.uturn.forward","Refazer (⇧⌘Z)",#selector(redoMark))
        divider()
        setup(NSButton(),"square.and.arrow.down","Salvar como… (⌘S)",#selector(save))
        let copy = NSButton()
        setup(copy,"doc.on.doc","Copiar (⌘C ou Enter)",#selector(copyShot),width:86)
        copy.title = " Copiar"
        copy.font = .systemFont(ofSize:13,weight:.bold)
        copy.imagePosition = .noImage
        copy.layer?.backgroundColor = accent.cgColor
        copy.contentTintColor = navy
        setup(NSButton(),"xmark","Cancelar (Esc)",#selector(cancelShot))
        refresh()
    }
    required init?(coder:NSCoder) { nil }
    func setup(_ b:NSButton,_ icon:String,_ title:String,_ action:Selector,width:CGFloat=32) {
        b.isBordered = false
        b.image = NSImage(systemSymbolName:icon,accessibilityDescription:title)?.withSymbolConfiguration(.init(pointSize:15,weight:.medium))
        b.imagePosition = .imageOnly
        b.toolTip = title
        b.setAccessibilityLabel(title)
        b.target = self
        b.action = action
        b.wantsLayer = true
        b.layer?.cornerRadius = 7
        b.contentTintColor = .white
        b.widthAnchor.constraint(equalToConstant:width).isActive = true
        b.heightAnchor.constraint(equalToConstant:32).isActive = true
        bar.addArrangedSubview(b)
    }
    func divider() {
        let line = NSBox()
        line.boxType = .custom
        line.borderWidth = 0
        line.fillColor = .white.withAlphaComponent(0.22)
        line.widthAnchor.constraint(equalToConstant:1).isActive = true
        line.heightAnchor.constraint(equalToConstant:20).isActive = true
        bar.addArrangedSubview(line)
    }
    func positionBar() {
        bar.isHidden = selection.isEmpty || resizing || moveOrigin != nil || draft != nil || field != nil
        if bar.isHidden { return }
        let size = bar.fittingSize
        let under = selection.minY-size.height-12
        let over = selection.maxY+12
        let limit = bounds.height-size.height-38
        var y:CGFloat
        if above { y = under < 12 || over > limit ? max(12,selection.maxY-size.height-12) : over }
        else if under >= 12 { y = under }
        else if over <= limit { y = over }
        else { y = max(12,selection.minY+12) }
        bar.frame = CGRect(x:max(8,min(selection.midX-size.width/2,bounds.width-size.width-8)),y:min(limit,y),width:size.width,height:size.height)
    }
    func refresh() {
        for b in buttons {
            b.layer?.backgroundColor = b.tag == tool.rawValue ? accent.withAlphaComponent(0.20).cgColor : NSColor.clear.cgColor
            b.contentTintColor = b.tag == tool.rawValue ? accent : .white
        }
        colorButton.contentTintColor = inks[ink]
        undoButton.isEnabled = !marks.isEmpty
        redoButton.isEnabled = !redoStack.isEmpty
        positionBar()
        window?.invalidateCursorRects(for:self)
        needsDisplay = true
    }
    override func resetCursorRects() {
        addCursorRect(bounds,cursor:.crosshair)
        if !selection.isEmpty {
            if tool == .move { addCursorRect(selection,cursor:.openHand) }
            if tool == .text { addCursorRect(selection,cursor:.iBeam) }
        }
        if !bar.isHidden { addCursorRect(bar.frame,cursor:.arrow) }
        if let field { addCursorRect(field.frame,cursor:.iBeam) }
    }
    func badge(_ text:String,x:CGFloat,y:CGFloat) {
        let attrs:[NSAttributedString.Key:Any] = [.font:NSFont.systemFont(ofSize:13,weight:.semibold),.foregroundColor:NSColor.white]
        let size = (text as NSString).size(withAttributes:attrs)
        let frame = CGRect(x:max(8,min(x,bounds.width-size.width-32)),y:max(8,min(y,bounds.height-64)),width:size.width+24,height:30)
        navy.setFill()
        NSBezierPath(roundedRect:frame,xRadius:10,yRadius:10).fill()
        (text as NSString).draw(at:CGPoint(x:frame.minX+12,y:frame.midY-size.height/2),withAttributes:attrs)
    }
    override func draw(_ dirtyRect:NSRect) {
        navy.setFill()
        bounds.fill()
        NSGraphicsContext.current?.cgContext.draw(picture.pixels,in:picture.frame)
        let shade = NSBezierPath(rect:bounds)
        shade.windingRule = .evenOdd
        if !selection.isEmpty { shade.appendRect(selection) }
        NSColor.black.withAlphaComponent(0.48).setFill()
        shade.fill()
        if selection.isEmpty {
            badge("Arraste para selecionar   ·   ⌘A Tela inteira   ·   Esc Cancelar",x:bounds.midX-190,y:bounds.maxY-82)
            return
        }
        NSGraphicsContext.saveGraphicsState()
        selection.clip()
        for mark in marks { mark.paint() }
        draft?.paint()
        NSGraphicsContext.restoreGraphicsState()
        accent.setStroke()
        let outline = NSBezierPath(rect:selection.insetBy(dx:-0.75,dy:-0.75))
        outline.lineWidth = 1.5
        outline.stroke()
        for p in selection.corners {
            accent.setFill()
            NSBezierPath(ovalIn:CGRect(x:p.x-4,y:p.y-4,width:8,height:8)).fill()
        }
        let px = picture.pixelRect(selection)
        if selection.maxY < bounds.maxY-68 && (bar.isHidden || bar.frame.maxY < selection.minY) {
            badge("\(Int(px.width)) × \(Int(px.height)) px",x:selection.minX,y:selection.maxY+9)
        } else if resizing {
            badge("\(Int(px.width)) × \(Int(px.height)) px",x:selection.minX,y:selection.minY-40)
        }
    }
    override func mouseDown(with event:NSEvent) {
        endText()
        window?.makeFirstResponder(self)
        let p = picture.frame.clamped(convert(event.locationInWindow,from:nil))
        initial = selection
        anchor = p
        if !selection.isEmpty, let i = selection.corners.firstIndex(where:{hypot(p.x-$0.x,p.y-$0.y)<9}) {
            anchor = selection.corners[(i+2)%4]
            resizing = true
        } else if selection.isEmpty || !selection.contains(p) {
            resizing = true
        } else if tool == .move || event.modifierFlags.contains(.option) {
            moveOrigin = selection
        } else if tool == .text {
            beginText(p)
        } else {
            draft = Mark(tool:tool,points:[p],ink:inks[ink],width:thickness)
        }
        refresh()
    }
    override func mouseDragged(with event:NSEvent) {
        var p = picture.frame.clamped(convert(event.locationInWindow,from:nil))
        if resizing {
            selection = dragRect(anchor,p)
        } else if let origin = moveOrigin {
            let f = picture.frame
            selection.origin.x = min(f.maxX-origin.width,max(f.minX,origin.minX+p.x-anchor.x))
            selection.origin.y = min(f.maxY-origin.height,max(f.minY,origin.minY+p.y-anchor.y))
        } else if draft != nil {
            p = selection.clamped(p)
            if tool == .pen { draft?.points.append(p) }
            else {
                if event.modifierFlags.contains(.shift) {
                    let dx = p.x-anchor.x, dy = p.y-anchor.y
                    if [.box,.oval].contains(tool) {
                        let side = min(abs(dx),abs(dy))
                        p = CGPoint(x:anchor.x+(dx<0 ? -side:side),y:anchor.y+(dy<0 ? -side:side))
                    } else if abs(dx)>abs(dy) { p.y = anchor.y } else { p.x = anchor.x }
                }
                draft?.points = [anchor,p]
            }
        }
        needsDisplay = true
    }
    override func mouseUp(with event:NSEvent) {
        if resizing && (selection.width<4 || selection.height<4) { selection = initial }
        resizing = false
        moveOrigin = nil
        if let mark = draft, mark.tool == .pen || mark.points.count>1 { append(mark) }
        draft = nil
        refresh()
    }
    func append(_ mark:Mark) { marks.append(mark); redoStack.removeAll() }
    func beginText(_ point:CGPoint) {
        let input = NSTextField()
        let font = NSFont.systemFont(ofSize:14+3*thickness,weight:.semibold)
        let height = ceil(font.ascender-font.descender)+10
        let x = max(selection.minX,min(point.x,selection.maxX-100))
        input.frame = CGRect(x:x,y:max(selection.minY,min(point.y-height/2,selection.maxY-height)),width:max(60,selection.maxX-x),height:height)
        input.font = font
        input.isBezeled = false
        input.backgroundColor = navy.withAlphaComponent(0.76)
        input.textColor = inks[ink]
        input.focusRingType = .none
        input.usesSingleLineMode = true
        input.placeholderString = "Digite e pressione Enter"
        input.delegate = self
        field = input
        addSubview(input)
        window?.makeFirstResponder(input)
    }
    func endText(cancel:Bool = false) {
        guard let input = field else { return }
        field = nil
        input.delegate = nil
        let text = input.currentEditor()?.string ?? input.stringValue
        if !cancel && !text.isEmpty {
            append(Mark(tool:.text,points:[CGPoint(x:input.frame.minX+2,y:input.frame.maxY-input.font!.ascender+input.font!.descender-2)],ink:inks[ink],width:thickness,text:text))
        }
        input.removeFromSuperview()
        window?.makeFirstResponder(self)
        refresh()
    }
    func controlTextDidEndEditing(_ obj:Notification) { endText() }
    func control(_ control:NSControl,textView:NSTextView,doCommandBy commandSelector:Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) { endText(); return true }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) { endText(cancel:true); return true }
        return false
    }
    @objc func selectTool(_ b:NSButton) { tool = Tool(rawValue:b.tag) ?? .arrow; refresh() }
    @objc func palette() {
        let menu = NSMenu()
        for (i,name) in ["Coral","Laranja","Amarelo","Verde","Azul","Violeta","Branco","Preto"].enumerated() {
            let item = menu.addItem(withTitle:name,action:#selector(setInk),keyEquivalent:"")
            item.tag = i; item.target = self; item.state = i == ink ? .on:.off
            item.image = NSImage(size:NSSize(width:16,height:16),flipped:false) { rect in
                inks[i].setFill(); NSBezierPath(ovalIn:rect).fill(); return true
            }
        }
        menu.popUp(positioning:nil,at:NSPoint(x:0,y:0),in:colorButton)
    }
    @objc func setInk(_ sender:NSMenuItem) { ink = sender.tag; refresh() }
    @objc func weights() {
        let menu = NSMenu()
        for w in [2,4,7,11] {
            let item = menu.addItem(withTitle:"Traço \(w) pt   ·   Texto \(14+3*w) pt",action:#selector(setWeight),keyEquivalent:"")
            item.tag = w; item.target = self; item.state = CGFloat(w)==thickness ? .on:.off
        }
        menu.popUp(positioning:nil,at:.zero,in:sizeButton)
    }
    @objc func setWeight(_ sender:NSMenuItem) { thickness = CGFloat(sender.tag) }
    @objc func undoMark() { if let m = marks.popLast() { redoStack.append(m) }; refresh() }
    @objc func redoMark() { if let m = redoStack.popLast() { marks.append(m) }; refresh() }
    @objc func cancelShot() { onFinish(nil) }
    @objc func copyShot() {
        endText()
        guard let image = picture.render(selection,marks:marks),let data = PictureFormat.png.encode(image) else { NSSound.beep(); return }
        if write(image,png:data,to:.general) { onFinish("Imagem copiada") } else { NSSound.beep() }
    }
    func write(_ image:CGImage,png data:Data,to pb:NSPasteboard) -> Bool {
        let item = NSPasteboardItem()
        item.setData(data,forType:.png)
        if let tiff = PictureFormat.tiff.encode(image) { item.setData(tiff,forType:.tiff) }
        pb.clearContents()
        return pb.writeObjects([item])
    }
    weak var panel:NSSavePanel?
    @objc func pickFormat(_ button:NSPopUpButton) {
        guard let panel, let kind = PictureFormat(rawValue:button.indexOfSelectedItem) else { return }
        let base = (panel.nameFieldStringValue as NSString).deletingPathExtension
        panel.allowedContentTypes = [kind.type]
        panel.nameFieldStringValue = base + "." + kind.ext
    }
    @objc func save() {
        endText()
        guard !selection.isEmpty, let window else { return }
        let dialog = NSSavePanel()
        panel = dialog
        let popup = NSPopUpButton(frame:NSRect(x:0,y:0,width:160,height:30))
        popup.addItems(withTitles:PictureFormat.allCases.map(\.name))
        popup.selectItem(at:format.rawValue)
        popup.target = self
        popup.action = #selector(pickFormat)
        let row = NSStackView(views:[NSTextField(labelWithString:"Formato"),popup])
        row.frame = NSRect(x:0,y:0,width:240,height:36)
        dialog.accessoryView = row
        dialog.allowedContentTypes = [format.type]
        dialog.canCreateDirectories = true
        dialog.isExtensionHidden = false
        let date = DateFormatter()
        date.dateFormat = "yyyy-MM-dd HH.mm.ss"
        dialog.nameFieldStringValue = "Risca " + date.string(from:Date()) + "." + format.ext
        dialog.beginSheetModal(for:window) { [weak self] response in
            guard let self,response == .OK,let url = dialog.url,let kind = PictureFormat(rawValue:popup.indexOfSelectedItem) else { return }
            do {
                guard let image = self.picture.render(self.selection,marks:self.marks), let data = kind.encode(image) else { throw CocoaError(.fileWriteUnknown) }
                try data.write(to:url,options:.atomic)
                UserDefaults.standard.set(kind.rawValue,forKey:"format")
                self.onFinish("Imagem salva")
            } catch { NSAlert(error:error).beginSheetModal(for:window) }
        }
    }
    override func performKeyEquivalent(with event:NSEvent) -> Bool {
        guard event.modifierFlags.contains(.command) else { return super.performKeyEquivalent(with:event) }
        let key = event.charactersIgnoringModifiers?.lowercased()
        if field != nil && key != "s" { return super.performKeyEquivalent(with:event) }
        switch key {
        case "c" where !selection.isEmpty: copyShot()
        case "s": save()
        case "z": event.modifierFlags.contains(.shift) ? redoMark() : undoMark()
        case "a": selection = picture.frame; refresh()
        case "w": cancelShot()
        default: return super.performKeyEquivalent(with:event)
        }
        return true
    }
    override func keyDown(with event:NSEvent) {
        switch event.keyCode {
        case 53: cancelShot()
        case 36,76: if !selection.isEmpty { copyShot() }
        case 51: undoMark()
        case 48: above.toggle(); positionBar()
        default:
            if let t = Tool.allCases.first(where:{ $0.key == event.charactersIgnoringModifiers?.lowercased() }) { tool = t; refresh() }
            else { super.keyDown(with:event) }
        }
    }
}
