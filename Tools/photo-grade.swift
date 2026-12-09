import Foundation
import CoreImage
import CoreImage.CIFilterBuiltins
import ImageIO
import UniformTypeIdentifiers

// Adatta una foto ai toni di About Napoli e la salva in HEIC, lato lungo 1200 px.
// Uso: swift Tools/photo-grade.swift ingresso.jpg uscita.heic [anteprima.jpg]
// Ritocco leggero: un po' più calda, saturazione appena smorzata (i blu e i verdi accesi non stonano
// accanto all'arancio mattone), ombre appena sollevate per un aspetto morbido. Mai filtri vistosi.
let args = CommandLine.arguments
let input = URL(fileURLWithPath: args[1])
let output = URL(fileURLWithPath: args[2])
let context = CIContext(options: [.workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!])

guard let source = CGImageSourceCreateWithURL(input as CFURL, nil),
      let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: 1200
      ] as CFDictionary) else { print("illeggibile"); exit(1) }
var image = CIImage(cgImage: cg)

let warm = CIFilter.temperatureAndTint()
warm.inputImage = image
warm.neutral = CIVector(x: 6500, y: 0)
warm.targetNeutral = CIVector(x: 5900, y: 4)
image = warm.outputImage!

let controls = CIFilter.colorControls()
controls.inputImage = image
controls.saturation = 0.9
controls.contrast = 1.02
controls.brightness = 0.005
image = controls.outputImage!

let curve = CIFilter.toneCurve()
curve.inputImage = image
curve.point0 = CGPoint(x: 0, y: 0.035)
curve.point1 = CGPoint(x: 0.25, y: 0.26)
curve.point2 = CGPoint(x: 0.5, y: 0.51)
curve.point3 = CGPoint(x: 0.75, y: 0.755)
curve.point4 = CGPoint(x: 1, y: 0.985)
image = curve.outputImage!

let space = CGColorSpace(name: CGColorSpace.displayP3)!
try context.writeHEIFRepresentation(of: image, to: output, format: .RGBA8, colorSpace: space,
                                    options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.55])
if args.count > 3 {
    try context.writeJPEGRepresentation(of: image, to: URL(fileURLWithPath: args[3]), colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                                        options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.8])
}
print("ok")
