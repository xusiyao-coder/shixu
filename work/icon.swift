import AppKit
for size in [16,32,128,256,512] {
 for scale in [1,2] {
 let n = size*scale
 let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
 NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)
 let ctx = NSGraphicsContext.current!.cgContext
 ctx.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
 let bg = NSBezierPath(roundedRect:NSRect(x:92,y:92,width:840,height:840),xRadius:188,yRadius:188)
 NSGradient(starting:NSColor(red:1,green:0.57,blue:0.26,alpha:1),ending:NSColor(red:0.9,green:0.24,blue:0.1,alpha:1))!.draw(in:bg,angle:-90)
 NSColor.white.set()
 let check = NSBezierPath()
 check.move(to:NSPoint(x:277,y:547)); check.line(to:NSPoint(x:444,y:380)); check.line(to:NSPoint(x:749,y:685))
 check.lineWidth=105; check.lineCapStyle = .round; check.lineJoinStyle = .round; check.stroke()
 NSColor.white.withAlphaComponent(0.7).set()
 NSBezierPath(roundedRect:NSRect(x:285,y:685,width:189,height:64),xRadius:32,yRadius:32).fill()
 try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"work/AppIcon.iconset/icon_\(size)x\(size)\(scale==2 ? "@2x" : "").png"))
 }
}
