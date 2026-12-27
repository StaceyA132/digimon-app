import SwiftUI
import UIKit

/// A downloaded picture, and whether its background is see-through.
struct DigimonPicture {
    let image: UIImage
    /// Pictures with a see-through background can pop out of the screen.
    let isCutOut: Bool

    /// Some Digimon only have a tiny picture. It stays inside the screen, with crisp pixels instead of a blur.
    var isTiny: Bool { max(image.size.width, image.size.height) * image.scale < 160 }
    var popsOut: Bool { isCutOut && !isTiny }
    var resizing: Image.Interpolation { isTiny ? .none : .high }

    static func load(_ address: String?) async -> DigimonPicture? {
        guard let address, let url = URL(string: address),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let image = UIImage(data: data) else { return nil }
        if hasClearCorners(image) { return DigimonPicture(image: image, isCutOut: true) }
        return DigimonPicture(image: withoutWhite(image) ?? image, isCutOut: false)
    }

    /// Makes white see-through, and pale colors partly see-through, so the screen shows behind the Digimon.
    private static func withoutWhite(_ image: UIImage) -> UIImage? {
        guard let source = image.cgImage,
              let context = CGContext(
                data: nil, width: source.width, height: source.height, bitsPerComponent: 8, bytesPerRow: source.width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }
        let area = CGRect(x: 0, y: 0, width: source.width, height: source.height)
        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        context.fill(area)
        context.draw(source, in: area)
        guard let pixels = context.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        for start in stride(from: 0, to: source.width * source.height * 4, by: 4) {
            let white = min(pixels[start], pixels[start + 1], pixels[start + 2])
            for channel in 0..<3 { pixels[start + channel] -= white }
            pixels[start + 3] = 255 - white
        }
        return context.makeImage().map { UIImage(cgImage: $0) }
    }

    /// Shrinks the picture to 16 by 16 and checks that all four corners are see-through.
    private static func hasClearCorners(_ image: UIImage) -> Bool {
        let side = 16
        guard let source = image.cgImage,
              let context = CGContext(
                data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return false }
        context.draw(source, in: CGRect(x: 0, y: 0, width: side, height: side))
        guard let pixels = context.data?.assumingMemoryBound(to: UInt8.self) else { return false }
        let last = side - 1
        return [(0, 0), (last, 0), (0, last), (last, last)].allSatisfy { x, y in
            pixels[(y * side + x) * 4 + 3] < 60
        }
    }
}
