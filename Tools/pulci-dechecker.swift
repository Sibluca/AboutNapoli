// Usage: swiftc -O Tools/pulci-dechecker.swift -o /tmp/dechecker && /tmp/dechecker drawing.webp output.png
// For Pulcì drawings that arrive with the "fake transparency" checkerboard printed inside (no alpha channel).
// Then crop to the edges and scale to 900 px before putting it in Assets.xcassets.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Removes a "drawn" checkerboard (fake transparency) around an illustration.
// A pixel is checkerboard when it is neutral grey and both dark and light squares are around it;
// only large areas like that are removed, then the halo is cleaned up and the edge is feathered by 1 px.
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
// Integral images of the dark and light squares.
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

// Connected components: only the large ones are removed.
var bg = [Bool](repeating: false, count: n), seen = [Bool](repeating: false, count: n)
var stack = [Int](), comp = [Int]()
for start in 0..<n where cand[start] && !seen[start] {
    stack = [start]; comp = []; seen[start] = true
    while let i = stack.popLast() { comp.append(i); let x = i % w, y = i / w
        for (nx, ny) in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)] where nx >= 0 && ny >= 0 && nx < w && ny < h {
            let j = ny * w + nx; if cand[j] && !seen[j] { seen[j] = true; stack.append(j) } } }
    if comp.count >= 600 { for i in comp { bg[i] = true } }
}
// Halo: neutral greys touching the background.
for _ in 0..<3 {
    var add = [Int]()
    for y in 1..<(h-1) { for x in 1..<(w-1) { let i = y * w + x
        if !bg[i] && neutral[i] && value[i] >= 100 && value[i] <= 235 && (bg[i-1] || bg[i+1] || bg[i-w] || bg[i+w]) { add.append(i) } } }
    for i in add { bg[i] = true }
}
// Grey-blue fragments between the brushstrokes of the edge: low saturation and touching the background.
for _ in 0..<5 {
    var add = [Int]()
    for y in 1..<(h-1) { for x in 1..<(w-1) { let i = y * w + x
        let r = Int(d[i*4]), g = Int(d[i*4+1]), b = Int(d[i*4+2])
        if !bg[i] && max(r, g, b) - min(r, g, b) <= 30 && value[i] >= 110 && value[i] <= 232 && (bg[i-1] || bg[i+1] || bg[i-w] || bg[i+w]) { add.append(i) } } }
    for i in add { bg[i] = true }
}
// Small islands left inside the background.
var seen2 = [Bool](repeating: false, count: n)
for start in 0..<n where !bg[start] && !seen2[start] {
    var st = [start], comp2 = [Int](); seen2[start] = true
    while let i = st.popLast() { comp2.append(i); let x = i % w, y = i / w
        for (nx, ny) in [(x-1,y),(x+1,y),(x,y-1),(x,y+1)] where nx >= 0 && ny >= 0 && nx < w && ny < h {
            let j = ny * w + nx; if !bg[j] && !seen2[j] { seen2[j] = true; st.append(j) } } }
    if comp2.count < 150 { for i in comp2 { bg[i] = true } }
}
// Image edges (the passes above skip them): removed when the next pixel inwards is background.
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
print("removed", removed, "of", n)
