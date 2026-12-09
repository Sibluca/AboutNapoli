import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Divide il Pulcinella della Home in tre strati allineati: corpo, mano, trattini gialli.
// Uso (dalla cartella del progetto), partendo dall'illustrazione in PNG su fondo bianco:
//   swift Tools/pulci-cutout.swift pulci.png pulci-scontornato.png      (scontorno con Apple Vision)
//   swift Tools/pulci-layers.swift pulci.png pulci-scontornato.png cartella
// Poi ridurre a 900 px di larghezza e copiare body/hand/lines.png negli asset pulci_home_*.
// I poligoni della mano sono in coordinate dell'illustrazione di 1414 × 2000 px: con un altro disegno vanno rifatti.
let a = CommandLine.arguments
func load(_ p: String) -> CGImage { CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil)!, 0, nil)! }
let original = load(a[1]), cutout = load(a[2]); let out = a[3]
let W = cutout.width, H = cutout.height
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func context() -> CGContext {
    CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: space,
              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
// Coordinate dall'alto a sinistra dell'originale 1414x2000.
func path(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
    let p = CGMutablePath(); p.addLines(between: pts.map { CGPoint(x: $0.0, y: CGFloat(H) - $0.1) }); p.closeSubpath(); return p
}
let hand = path([(731,714),(746,696),(780,686),(815,692),(840,706),(852,690),(880,640),(886,560),(893,470),(1330,470),(1330,900),(1240,905),(1185,958),(1150,984),(1120,1007),(1085,1031),(1052,1052),(1037,1088),(1012,1123),(985,1140),(950,1114),(925,1064),(905,1018),(880,1012),(850,1000),(835,950),(822,915),(808,872),(793,833),(776,800),(760,772),(746,746)])
// Parte della mano davanti allo sfondo (dita e palmo in alto a destra): si toglie dal corpo.
let overBackground = path([(852,690),(880,640),(886,560),(893,470),(1330,470),(1330,900),(1240,905),(1185,958),(1150,984),(1120,1007),(1085,1031),(1000,900),(930,800),(895,740)])
let full = CGRect(x: 0, y: 0, width: W, height: H)

let body = context(); body.draw(cutout, in: full)
body.addPath(overBackground); body.setBlendMode(.clear); body.fillPath()

let handCtx = context(); handCtx.addPath(hand); handCtx.clip(); handCtx.draw(cutout, in: full)

// Trattini gialli: alfa dal "giallo" di ogni pixel dell'originale (sfondo bianco → trasparente).
let lines = context()
let src = context(); src.draw(original, in: full)
let s = src.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)
let d = lines.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)
let lineColor: (Double, Double, Double) = (0.976, 0.725, 0.180)
for y in 0..<H { for x in 0..<W {
    // Solo nella zona dei trattini, in alto a destra della mano.
    guard x > 1000, y > 300, y < 640 else { continue }   // y dall'alto (CGContext scrive dall'alto)
    let i = (y * W + x) * 4
    let r = Double(s[i]), g = Double(s[i+1]), b = Double(s[i+2])
    let yellow = (min(r, g) - b) / 255
    let alpha = max(0, min(1, (yellow - 0.12) / 0.45))
    guard alpha > 0, r > 150 else { continue }
    d[i] = UInt8(lineColor.0 * 255 * alpha); d[i+1] = UInt8(lineColor.1 * 255 * alpha); d[i+2] = UInt8(lineColor.2 * 255 * alpha); d[i+3] = UInt8(255 * alpha)
}}

// Riquadro comune a tutti gli strati.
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
    CGImageDestinationAddImage(dest, img, [kCGImagePropertyPNGDictionary: [kCGImagePropertyPNGDescription: "Pulcì della Home, strato \(name): dall'illustrazione fornita dal team, scontornata con Apple Vision e divisa in strati con Tools/pulci-layers.swift."]] as CFDictionary)
    CGImageDestinationFinalize(dest)
}
save(body, "body.png"); save(handCtx, "hand.png"); save(lines, "lines.png")
func unit(_ x: Double, _ y: Double) -> String {
    String(format: "UnitPoint(x: %.3f, y: %.3f)", (x - Double(crop.minX)) / Double(crop.width), (y - Double(crop.minY)) / Double(crop.height))
}
print("riquadro", crop)
print("polso (perno):", unit(985, 1132))
print("palmo (tocco):", unit(1030, 870))
print("trattini:", unit(1190, 470))
