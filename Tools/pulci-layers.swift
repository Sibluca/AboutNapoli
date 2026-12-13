import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Splits the old Home Pulcinella into three aligned layers: body, hand, yellow dashes.
// Usage (from the project folder), starting from the PNG illustration on a white background:
//   swift Tools/pulci-cutout.swift pulci.png pulci-cutout.png      (cutout with Apple Vision)
//   swift Tools/pulci-layers.swift pulci.png pulci-cutout.png folder
// Then scale to 900 px wide and copy body/hand/lines.png into the pulci_home_* assets.
// The hand polygons are in coordinates of the 1414 × 2000 px illustration: another drawing needs new ones.
let a = CommandLine.arguments
func load(_ p: String) -> CGImage { CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil)!, 0, nil)! }
let original = load(a[1]), cutout = load(a[2]); let out = a[3]
let W = cutout.width, H = cutout.height
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func context() -> CGContext {
    CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: space,
              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
// Coordinates from the top left of the 1414x2000 original.
func path(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
    let p = CGMutablePath(); p.addLines(between: pts.map { CGPoint(x: $0.0, y: CGFloat(H) - $0.1) }); p.closeSubpath(); return p
}
let hand = path([(731,714),(746,696),(780,686),(815,692),(840,706),(852,690),(880,640),(886,560),(893,470),(1330,470),(1330,900),(1240,905),(1185,958),(1150,984),(1120,1007),(1085,1031),(1052,1052),(1037,1088),(1012,1123),(985,1140),(950,1114),(925,1064),(905,1018),(880,1012),(850,1000),(835,950),(822,915),(808,872),(793,833),(776,800),(760,772),(746,746)])
// The part of the hand in front of the background (fingers and palm, top right): removed from the body.
let overBackground = path([(852,690),(880,640),(886,560),(893,470),(1330,470),(1330,900),(1240,905),(1185,958),(1150,984),(1120,1007),(1085,1031),(1000,900),(930,800),(895,740)])
let full = CGRect(x: 0, y: 0, width: W, height: H)

let body = context(); body.draw(cutout, in: full)
body.addPath(overBackground); body.setBlendMode(.clear); body.fillPath()

let handCtx = context(); handCtx.addPath(hand); handCtx.clip(); handCtx.draw(cutout, in: full)

// Yellow dashes: alpha from the "yellowness" of each pixel of the original (white background → transparent).
let lines = context()
let src = context(); src.draw(original, in: full)
let s = src.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)
let d = lines.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)
let lineColor: (Double, Double, Double) = (0.976, 0.725, 0.180)
for y in 0..<H { for x in 0..<W {
    // Only in the dashes' area, top right of the hand.
    guard x > 1000, y > 300, y < 640 else { continue }   // y from the top (CGContext writes from the top)
    let i = (y * W + x) * 4
    let r = Double(s[i]), g = Double(s[i+1]), b = Double(s[i+2])
    let yellow = (min(r, g) - b) / 255
    let alpha = max(0, min(1, (yellow - 0.12) / 0.45))
    guard alpha > 0, r > 150 else { continue }
    d[i] = UInt8(lineColor.0 * 255 * alpha); d[i+1] = UInt8(lineColor.1 * 255 * alpha); d[i+2] = UInt8(lineColor.2 * 255 * alpha); d[i+3] = UInt8(255 * alpha)
}}

// The frame shared by all the layers.
var minX = W, minY = H, maxX = 0, maxY = 0
for c in [body, handCtx, lines] {
    let p = c.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)
    for y in 0..<H { for x in 0..<W where p[(y * W + x) * 4 + 3] > 8 {
        minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
    }}
}
let m = 12
let crop = CGRect(x: max(0, minX - m), y: max(0, minY - m), width: min(W, maxX + m) - max(0, minX - m), height: min(H, maxY + m) - max(0, minY - m))
func save(_ c: CGContext, _ name: String) {
    let img = c.makeImage()!.cropping(to: crop)!
    let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out + "/" + name) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, img, [kCGImagePropertyPNGDictionary: [kCGImagePropertyPNGDescription: "Pulcì of the Home screen, layer \(name): from the illustration provided by the team, cut out with Apple Vision and split into layers with Tools/pulci-layers.swift."]] as CFDictionary)
    CGImageDestinationFinalize(dest)
}
save(body, "body.png"); save(handCtx, "hand.png"); save(lines, "lines.png")
func unit(_ x: Double, _ y: Double) -> String {
    String(format: "UnitPoint(x: %.3f, y: %.3f)", (x - Double(crop.minX)) / Double(crop.width), (y - Double(crop.minY)) / Double(crop.height))
}
print("frame", crop)
print("wrist (pivot):", unit(985, 1132))
print("palm (tap):", unit(1030, 870))
print("dashes:", unit(1190, 470))
