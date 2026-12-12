// Renders the 1024x1024 app icon at build time so no binary file lives in the repo.
// Design: ruled notebook lines on paper, one vermilion check mark.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                          bytesPerRow: 0, space: cs,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { exit(1) }
let S = CGFloat(size)
// paper background
ctx.setFillColor(red: 0.980, green: 0.973, blue: 0.957, alpha: 1)
ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))
// notebook spine line (left margin)
ctx.setStrokeColor(red: 0.780, green: 0.243, blue: 0.114, alpha: 0.55)
ctx.setLineWidth(S * 0.012)
ctx.move(to: CGPoint(x: S * 0.24, y: S * 0.10))
ctx.addLine(to: CGPoint(x: S * 0.24, y: S * 0.90))
ctx.strokePath()
// ruled lines
ctx.setStrokeColor(red: 0.110, green: 0.102, blue: 0.090, alpha: 0.35)
ctx.setLineWidth(S * 0.014)
ctx.setLineCap(.round)
for i in 0..<4 {
    let y = S * (0.30 + 0.16 * CGFloat(i))
    ctx.move(to: CGPoint(x: S * 0.34, y: y))
    ctx.addLine(to: CGPoint(x: S * 0.84, y: y))
    ctx.strokePath()
}
// vermilion check over the second line
ctx.setStrokeColor(red: 0.780, green: 0.243, blue: 0.114, alpha: 1)
ctx.setLineWidth(S * 0.055)
ctx.setLineJoin(.round)
let check = CGMutablePath()
check.move(to: CGPoint(x: S * 0.36, y: S * 0.52))
check.addLine(to: CGPoint(x: S * 0.50, y: S * 0.38))
check.addLine(to: CGPoint(x: S * 0.80, y: S * 0.70))
ctx.addPath(check)
ctx.strokePath()

guard let img = ctx.makeImage() else { exit(1) }
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png"
let url = URL(fileURLWithPath: out)
guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { exit(1) }
CGImageDestinationAddImage(dest, img, nil)
guard CGImageDestinationFinalize(dest) else { exit(1) }
print("wrote \(out)")
