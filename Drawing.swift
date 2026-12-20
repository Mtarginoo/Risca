import AppKit
import UniformTypeIdentifiers

extension NSColor {
    convenience init(rgb: Int) {
        self.init(srgbRed: CGFloat(rgb >> 16)/255, green: CGFloat((rgb >> 8)&255)/255, blue:CGFloat(rgb&255)/255, alpha:1)
    }
}
let accent = NSColor(rgb:0x68F2CB)
let navy = NSColor(rgb:0x182139)
let inks: [NSColor] = [0xFF485B,0xFFAE23,0xFFE043,0x19D899,0x278BFF,0xAC65FF,0xFFFFFF,0x0D1322].map(NSColor.init(rgb:))

enum Tool: Int, CaseIterable {
    case move, pen, line, arrow, box, oval, marker, text, cover
    var symbol: String { ["arrow.up.and.down.and.arrow.left.and.right","pencil.tip","line.diagonal","arrow.up.right","rectangle","circle","highlighter","textformat","rectangle.fill"][rawValue] }
    var title: String { ["Mover recorte","Mão livre","Linha","Seta","Retângulo","Elipse","Marca-texto","Texto","Cobrir com preto"][rawValue] }
    var key: String { ["v","p","l","a","r","o","m","t","b"][rawValue] }
}
func dragRect(_ a:CGPoint, _ b:CGPoint) -> CGRect {
    CGRect(x:min(a.x,b.x), y:min(a.y,b.y),width:abs(a.x-b.x),height:abs(a.y-b.y))
}
extension CGRect {
    func clamped(_ p:CGPoint) -> CGPoint { CGPoint(x:min(max(minX,p.x),maxX), y:min(max(minY,p.y),maxY)) }
    var corners:[CGPoint] { [CGPoint(x:minX,y:minY),CGPoint(x:maxX,y:minY),CGPoint(x:maxX,y:maxY),CGPoint(x:minX,y:maxY)] }
}
struct Mark {
    var tool:Tool
    var points:[CGPoint]
    var ink:NSColor
    var width:CGFloat
    var text = ""
    var font:NSFont { .systemFont(ofSize:14 + 3 * width,weight:.semibold) }
    func paint() {
        guard let a = points.first, let b = points.last else { return }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        let area = dragRect(a,b)
        ink.set()
        let path = NSBezierPath()
        path.lineWidth = width
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        switch tool {
        case .move: return
        case .text:
            (text as NSString).draw(at:a,withAttributes:[.font:font,.foregroundColor:ink])
            return
        case .cover:
            NSColor.black.setFill()
            area.integral.fill()
            return
        case .box: path.appendRect(area)
        case .oval: path.appendOval(in:area)
        case .marker:
            ink.withAlphaComponent(0.39).setFill()
            area.fill()
            return
        case .line, .arrow:
            path.move(to:a)
            path.line(to:b)
            if tool == .arrow {
                let angle = atan2(b.y-a.y,b.x-a.x)
                let len = min(hypot(b.x-a.x,b.y-a.y)*0.52, 9+width*3)
                for offset:CGFloat in [-0.52,0.52] {
                    path.move(to:b)
                    path.line(to:CGPoint(x:b.x-len*cos(angle+offset),y:b.y-len*sin(angle+offset)))
                }
            }
        case .pen:
            if points.count == 1 {
                NSBezierPath(ovalIn:CGRect(x:a.x-width/2,y:a.y-width/2,width:width,height:width)).fill()
                return
            }
            path.move(to:a)
            for p in points.dropFirst() { path.line(to:p) }
        }
        path.stroke()
    }
}

enum PictureFormat: Int, CaseIterable {
    case png, jpeg, tiff
    var type: UTType { [.png,.jpeg,.tiff][rawValue] }
    var name:String { ["PNG","JPEG","TIFF"][rawValue] }
    var ext:String { ["png","jpg","tiff"][rawValue] }
    func encode(_ image:CGImage) -> Data? {
        let rep = NSBitmapImageRep(cgImage:image)
        switch self {
        case .png: return rep.representation(using:.png,properties:[:])
        case .jpeg: return rep.representation(using:.jpeg,properties:[.compressionFactor:0.93])
        case .tiff: return rep.representation(using:.tiff,properties:[:])
        }
    }
}
struct Picture {
    let pixels:CGImage
    let frame:CGRect
    var scale:CGFloat { CGFloat(pixels.width)/frame.width }
    func pixelRect(_ selection:CGRect) -> CGRect {
        let s = selection.intersection(frame)
        guard !s.isNull, !s.isEmpty else { return .zero }
        let sx = scale, sy = CGFloat(pixels.height)/frame.height
        return dragRect(CGPoint(x:((s.minX-frame.minX)*sx).rounded(),y:((frame.maxY-s.maxY)*sy).rounded()),
                    CGPoint(x:((s.maxX-frame.minX)*sx).rounded(),y:((frame.maxY-s.minY)*sy).rounded()))
    }
    func render(_ selection:CGRect, marks:[Mark]) -> CGImage? {
        let crop = pixelRect(selection)
        guard crop.width>0,crop.height>0, let image = pixels.cropping(to:crop) else { return nil }
        if marks.isEmpty { return image }
        guard let ctx = CGContext(data:nil,width:image.width,height:image.height,bitsPerComponent:8,bytesPerRow:0,
            space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(image,in:CGRect(x:0,y:0,width:image.width,height:image.height))
        ctx.translateBy(x:-crop.minX,y:crop.maxY-CGFloat(pixels.height))
        ctx.scaleBy(x:scale,y:CGFloat(pixels.height)/frame.height)
        ctx.translateBy(x:-frame.minX,y:-frame.minY)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext:ctx,flipped:false)
        for mark in marks { mark.paint() }
        NSGraphicsContext.restoreGraphicsState()
        return ctx.makeImage()
    }
}
