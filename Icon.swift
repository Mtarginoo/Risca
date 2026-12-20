import AppKit
let dir = URL(fileURLWithPath:"build/AppIcon.iconset")
try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
for side in [16,32,128,256,512] {
 for scale in [1,2] {
    let pixels = side * scale
    let image = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:pixels,pixelsHigh:pixels,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:image)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x:CGFloat(pixels)/1024,y:CGFloat(pixels)/1024)
    func color(_ hex:Int) -> NSColor {
        NSColor(srgbRed: CGFloat(hex >> 16)/255, green:CGFloat((hex >> 8)&255)/255,blue:CGFloat(hex&255)/255,alpha:1)
    }
    let tile = NSBezierPath(roundedRect:NSRect(x:92,y:92,width:840,height:840),xRadius:188,yRadius:188)
    ctx.saveGState()
    ctx.setShadow(offset:CGSize(width:0,height:-14),blur:24,color:NSColor.black.withAlphaComponent(0.24).cgColor)
    tile.fill()
    ctx.restoreGState()
    tile.addClip()
    NSGradient(starting:color(0x101629),ending:color(0x394676))!.draw(in:tile,angle:75)
    let frame = NSBezierPath()
    for corner in [CGPoint(x:238,y:238),CGPoint(x:786,y:238),CGPoint(x:238,y:786),CGPoint(x:786,y:786)] {
        let dx:CGFloat = corner.x < 500 ? 1 : -1
        let dy:CGFloat = corner.y < 500 ? 1 : -1
        frame.move(to:CGPoint(x:corner.x+dx*124,y:corner.y))
        frame.line(to:CGPoint(x:corner.x+dx*55,y:corner.y))
        frame.curve(to:CGPoint(x:corner.x,y:corner.y+dy*55),controlPoint1:corner,controlPoint2:corner)
        frame.line(to:CGPoint(x:corner.x,y:corner.y+dy*124))
    }
    frame.lineCapStyle = .round
    frame.lineWidth = 55
    color(0xA6B6FC).setStroke()
    frame.stroke()
    ctx.translateBy(x:512,y:512)
    ctx.rotate(by:.pi/4)
    let nib = NSBezierPath()
    nib.move(to:CGPoint(x:-245,y:0))
    nib.line(to:CGPoint(x:-115,y:86))
    nib.line(to:CGPoint(x:111,y:86))
    nib.line(to:CGPoint(x:111,y:-86))
    nib.line(to:CGPoint(x:-115,y:-86))
    nib.close()
    color(0x68F2CB).setFill()
    nib.fill()
    let tip = NSBezierPath(roundedRect:CGRect(x:143,y:-86,width:99,height:172),xRadius:32,yRadius:32)
    color(0xF4FFFF).setFill()
    tip.fill()
    color(0x167D85).setFill()
    NSBezierPath(roundedRect:CGRect(x:-106,y:-38,width:170,height:27),xRadius:13,yRadius:13).fill()
    NSGraphicsContext.current = nil
    try image.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent("icon_\(side)x\(side)\(scale == 1 ? "" : "@2x").png"))
 }
}
