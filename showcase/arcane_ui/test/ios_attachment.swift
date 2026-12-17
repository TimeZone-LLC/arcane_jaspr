import CoreGraphics
import Foundation
import ImageIO

// PHPicker may re-encode PNG data. Compare the rendered pixels in one color space.
func pixels(_ url: URL) -> [UInt8] {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
          image.width == 1024, image.height == 1024 else {
        fatalError("Expected the 1024 × 1024 fixture at \(url.lastPathComponent)")
    }
    var data = [UInt8](repeating: 0, count: image.width * image.height * 4)
    data.withUnsafeMutableBytes { buffer in
        let context = CGContext(data: buffer.baseAddress, width: image.width, height: image.height,
                                bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
    return data
}

guard CommandLine.arguments.count == 3 else {
    fatalError("Pass the fixture and the simulator's arcane-files directory.")
}
let expected = pixels(URL(fileURLWithPath: CommandLine.arguments[1]))
let saved = try FileManager.default.contentsOfDirectory(
    at: URL(fileURLWithPath: CommandLine.arguments[2]), includingPropertiesForKeys: nil
).filter { $0.pathExtension.lowercased() == "png" }
guard saved.count == 1, pixels(saved[0]) == expected else {
    fatalError("The original attachment did not survive picker cancellation and rotation.")
}
print("All 1,048,576 saved pixels match the imported photo.")
