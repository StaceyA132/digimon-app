import UIKit

/// A downloaded picture, and whether its background is see-through.
struct DigimonPicture {
    let image: UIImage
    /// Pictures with a see-through background can pop out of the screen.
    let isCutOut: Bool

    static func load(_ address: String?) async -> DigimonPicture? {
        guard let address, let url = URL(string: address),
              let (data, _) = try? await URLSession.shared.data(from: url),
              let image = UIImage(data: data) else { return nil }
        return DigimonPicture(image: image, isCutOut: hasClearCorners(image))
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
