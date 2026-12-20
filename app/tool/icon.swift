// Run with "swift tool/icon.swift" from app/. Draw in a 1024-unit coordinate system.
import AppKit

func color(_ rgb: Int) -> NSColor {
  NSColor(srgbRed: CGFloat(rgb >> 16)/255, green: CGFloat((rgb >> 8) & 255)/255,
          blue: CGFloat(rgb & 255)/255, alpha: 1)
}

func icon(_ size: Int) -> Data {
  let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  let context = NSGraphicsContext(bitmapImageRep: bitmap)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = context
  let scale = CGFloat(size) / 1024
  context.cgContext.scaleBy(x: scale, y: scale)
  let tile = NSBezierPath(roundedRect: NSRect(x: 92,y: 92,width: 840,height: 840),
                          xRadius: 192, yRadius: 192)
  let shadow = NSShadow()
  shadow.shadowColor = NSColor.black.withAlphaComponent(0.32)
  shadow.shadowBlurRadius = 30 * scale
  shadow.shadowOffset = NSSize(width: 0,height: -14 * scale)
  NSGraphicsContext.saveGraphicsState()
  shadow.set()
  color(0x172453).setFill()
  tile.fill()
  NSGraphicsContext.restoreGraphicsState()
  tile.addClip()
  NSGradient(starting: color(0x10163e), ending: color(0x364dc0))!.draw(in: tile,angle: 65)
  if size >= 64 {
    NSColor.white.withAlphaComponent(0.12).setStroke()
    for i in 1...5 {
      let p = CGFloat(512 + (i-3)*128)
      let grid = NSBezierPath()
      grid.move(to: NSPoint(x:p,y:190)); grid.line(to:NSPoint(x:p,y:834))
      grid.move(to: NSPoint(x:190,y:p)); grid.line(to:NSPoint(x:834,y:p))
      grid.lineWidth = 5
      grid.stroke()
    }
  }
  func trace(_ points: [(Int,Int)], _ tint:Int) {
    let path = NSBezierPath()
    for (i,xy) in points.enumerated() {
      let p = NSPoint(x:xy.0,y:xy.1)
      if i == 0 { path.move(to:p) } else { path.line(to:p) }
    }
    path.lineJoinStyle = .round
    path.lineCapStyle = .round
    path.lineWidth = size <= 32 ? 78 : 62
    color(tint).setStroke()
    path.stroke()
  }
  trace([(195,578),(310,578),(453,291),(612,605),(705,432),(829,432)],0x48e4ea)
  trace([(195,402),(298,402),(452,738),(610,339),(717,562),(829,562)],0xffffff)
  NSColor.white.withAlphaComponent(0.28).setStroke()
  tile.lineWidth = 12
  tile.stroke()
  NSGraphicsContext.restoreGraphicsState()
  return bitmap.representation(using:.png,properties:[:])!
}

let mac = "macos/Runner/Assets.xcassets/AppIcon.appiconset/"
let sizes = [16,24,32,48,64,128,256,512,1024]
let images = sizes.map(icon)
var directory = Data([0,0,1,0,7,0])
var payload = Data()
func little(_ n:Int)->Data {
  var value = UInt32(n).littleEndian
  return withUnsafeBytes(of:&value) { Data($0) }
}
for (size,image) in zip(sizes,images) {
  if size != 24 && size != 48 {
    try image.write(to: URL(fileURLWithPath:mac+"app_icon_\(size).png"))
  }
  if size == 512 { try image.write(to:URL(fileURLWithPath:"assets/xvg-viewer.png")) }
  if size <= 256 {
    let width = UInt8(size % 256)
    directory.append(contentsOf:[width,width,0,0,1,0,32,0])
    directory.append(little(image.count))
    directory.append(little(6+7*16+payload.count))
    payload.append(image)
  }
}
try (directory+payload).write(to:URL(fileURLWithPath:"windows/runner/resources/app_icon.ico"))
