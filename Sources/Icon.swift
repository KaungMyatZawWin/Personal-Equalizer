import AppKit
let image = NSImage(size: NSSize(width: 512, height: 512))
image.lockFocus()
let square = NSBezierPath(roundedRect: NSRect(x: 40,y: 40,width: 432,height: 432), xRadius: 98,yRadius: 98)
NSGradient(starting: NSColor(white: 0.24, alpha: 1), ending: NSColor(white: 0.06, alpha: 1))!.draw(in: square,angle: -90)
for (i,height) in [94,196,276,144,224,110].enumerated() {
    let color = i < 3 ? NSColor(srgbRed: 0.36, green: 0.91, blue: 0.79, alpha: 1) : NSColor(srgbRed: 1, green: 0.68, blue: 0.4, alpha: 1)
    color.setFill()
    NSBezierPath(roundedRect: NSRect(x: 103+i*55,y: 256-height/2,width: 31,height: height),xRadius: 16,yRadius: 16).fill()
}
image.unlockFocus()
let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath:"build/icon.png"))
