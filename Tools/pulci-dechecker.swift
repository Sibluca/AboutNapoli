// Uso: swiftc -O Tools/pulci-dechecker.swift -o /tmp/dechecker && /tmp/dechecker disegno.webp uscita.png
// Per i disegni di Pulcì che arrivano con la scacchiera "finta trasparenza" stampata dentro (senza canale alfa).
// Poi ritaglia ai bordi e riduci a 900 px prima di metterlo in Assets.xcassets.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Toglie una scacchiera "disegnata" (finta trasparenza) intorno a un'illustrazione.
// Un pixel è scacchiera se è grigio neutro e nei dintorni ci sono sia quadretti scuri sia chiari;
// si tolgono solo le zone grandi così, poi si ripulisce l'alone e si sfuma il bordo di 1 px.
let input = URL(fileURLWithPath: CommandLine.arguments[1])
let output = URL(fileURLWithPath: CommandLine.arguments[2])
let img = CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(input as CFURL, nil)!, 0, nil)!
let w = img.width, h = img.height, n = w * h
var d = [UInt8](repeating: 0, count: n * 4)
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: &d, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))

var value = [Int](repeating: 0, count: n), neutral = [Bool](repeating: false, count: n)
for i in 0..<n {
    let r = Int(d[i*4]), g = Int(d[i*4+1]), b = Int(d[i*4+2])
    value[i] = (r + g + b) / 3
    neutral[i] = max(r, g, b) - min(r, g, b) <= 12
}
// Immagini integrali dei quadretti scuri e chiari.
func integral(_ test: (Int) -> Bool) -> [Int] {
    var s = [Int](repeating: 0, count: (w + 1) * (h + 1))
    for y in 0..<h { var row = 0
        for x in 0..<w { row += test(y * w + x) ? 1 : 0; s[(y + 1) * (w + 1) + x + 1] = s[y * (w + 1) + x + 1] + row } }
    return s
}
let darkI = integral { neutral[$0] && value[$0] >= 125 && value[$0] <= 170 }
let lightI = integral { neutral[$0] && value[$0] >= 195 && value[$0] <= 228 }
func count(_ s: [Int], _ x: Int, _ y: Int, _ r: Int) -> Int {
    let x0 = max(0, x - r), y0 = max(0, y - r), x1 = min(w, x + r + 1), y1 = min(h, y + r + 1)
    return s[y1 * (w + 1) + x1] - s[y0 * (w + 1) + x1] - s[y1 * (w + 1) + x0] + s[y0 * (w + 1) + x0]
}
var cand = [Bool](repeating: false, count: n)
for y in 0..<h { for x in 0..<w { let i = y * w + x
    if neutral[i] && value[i] >= 118 && value[i] <= 232 && count(darkI, x, y, 7) >= 10 && count(lightI, x, y, 7) >= 10 { cand[i] = true } } }

// Componenti connesse: si tolgono solo quelle grandi.
var bg = [Bool](repeating: false, count: n), seen = [Bool](repeating: false, count: n)
var stack = [Int](), comp = [Int]()
for start in 0..<n where cand[start] && !seen[start] {
    stack = [start]; comp = []; seen[start] = true
    while let i = stack.popLast() { comp.append(i); let x = i % w, y = i / w
        for (nx, ny) in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)] where nx >= 0 && ny >= 0 && nx < w && ny < h {
            let j = ny * w + nx; if cand[j] && !seen[j] { seen[j] = true; stack.append(j) } } }
    if comp.count >= 600 { for i in comp { bg[i] = true } }
}
// Alone: grigi neutri attaccati allo sfondo.
for _ in 0..<3 {
    var add = [Int]()
    for y in 1..<(h-1) { for x in 1..<(w-1) { let i = y * w + x
        if !bg[i] && neutral[i] && value[i] >= 100 && value[i] <= 235 && (bg[i-1] || bg[i+1] || bg[i-w] || bg[i+w]) { add.append(i) } } }
    for i in add { bg[i] = true }
}
// Frammenti grigio-azzurri tra le pennellate del bordo: poco saturi e attaccati allo sfondo.
for _ in 0..<5 {
    var add = [Int]()
    for y in 1..<(h-1) { for x in 1..<(w-1) { let i = y * w + x
        let r = Int(d[i*4]), g = Int(d[i*4+1]), b = Int(d[i*4+2])
        if !bg[i] && max(r, g, b) - min(r, g, b) <= 30 && value[i] >= 110 && value[i] <= 232 && (bg[i-1] || bg[i+1] || bg[i-w] || bg[i+w]) { add.append(i) } } }
    for i in add { bg[i] = true }
}
// Isole piccole rimaste dentro lo sfondo.
var seen2 = [Bool](repeating: false, count: n)
for start in 0..<n where !bg[start] && !seen2[start] {
    var st = [start], comp2 = [Int](); seen2[start] = true
    while let i = st.popLast() { comp2.append(i); let x = i % w, y = i / w
        for (nx, ny) in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)] where nx >= 0 && ny >= 0 && nx < w && ny < h {
            let j = ny * w + nx; if !bg[j] && !seen2[j] { seen2[j] = true; st.append(j) } } }
    if comp2.count < 150 { for i in comp2 { bg[i] = true } }
}
// Bordi dell'immagine (i passaggi sopra li saltano): via se il pixel accanto, verso l'interno, è sfondo.
for _ in 0..<3 {
    for x in 0..<w {
        if !bg[x] && neutral[x] && bg[w + x] { bg[x] = true }
        let b = (h - 1) * w + x
        if !bg[b] && neutral[b] && bg[b - w] { bg[b] = true }
    }
    for y in 0..<h {
        let l = y * w, r = y * w + w - 1
        if !bg[l] && neutral[l] && bg[l + 1] { bg[l] = true }
        if !bg[r] && neutral[r] && bg[r - 1] { bg[r] = true }
    }
}
var alpha = [Double](repeating: 1, count: n)
for i in 0..<n where bg[i] { alpha[i] = 0 }
var soft = alpha
for y in 1..<(h-1) { for x in 1..<(w-1) { let i = y * w + x
    var s = 0.0; for dy in -1...1 { for dx in -1...1 { s += alpha[i + dy * w + dx] } }
    soft[i] = min(alpha[i], s / 9 * 1.15) } }
var removed = 0
for i in 0..<n { let a = max(0, min(1, soft[i])); if a == 0 { removed += 1 }
    for c in 0..<3 { d[i*4+c] = UInt8(Double(d[i*4+c]) * a) }; d[i*4+3] = UInt8(a * 255) }
let out = CGContext(data: &d, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let dest = CGImageDestinationCreateWithURL(output as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, out.makeImage()!, nil); CGImageDestinationFinalize(dest)
print("tolti", removed, "su", n)
