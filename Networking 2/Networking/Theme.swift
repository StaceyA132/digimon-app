import SwiftUI
import UIKit

/// Colors and shapes borrowed from a Digivice: a blue shell, orange buttons and a pale green screen.
enum Theme {
    static let cobalt = Color(hex: 0x1D4FD7)
    static let shell = adaptive(light: 0x1D4FD7, dark: 0x173A9E)
    static let sheet = adaptive(light: 0xF5F7FB, dark: 0x0F1A2E)
    static let panel = adaptive(light: 0xFFFFFF, dark: 0x1B2A45)
    static let ink = adaptive(light: 0x14233A, dark: 0xEAF1FB)
    static let muted = adaptive(light: 0x52637C, dark: 0x9DB0CB)
    static let night = Color(hex: 0x0C1838)
    static let orange = Color(hex: 0xF58A1F)
    static let orangeEdge = Color(hex: 0xC96A0C)
    static let bezel = Color(hex: 0x1B2C47)
    // The screen stays pale in dark mode, like the real toy.
    static let screen = Color(hex: 0xD3DFC4)
    static let screenLine = Color(hex: 0xB9C8A8)

    /// A Digimon's page takes the color of its attribute. White text is readable on all of them.
    static func shell(forAttribute attribute: String?) -> Color {
        switch attribute?.lowercased() {
        case nil, "", "vaccine": shell
        case "data": adaptive(light: 0x14804A, dark: 0x0F5C36)
        case "virus": adaptive(light: 0x7A2AA5, dark: 0x571D78)
        default: adaptive(light: 0xA85208, dark: 0x7A3B06)
        }
    }

    /// The chunky font for names and titles.
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom("DelaGothicOne-Regular", size: size, relativeTo: style)
    }

    /// The pixel font for words that belong on a Digivice.
    static func pixel(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom("DotGothic16-Regular", size: size, relativeTo: style)
    }

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// A Digimon's picture on the Digivice's pixel screen.
struct DigiviceScreen: View {
    let imageURL: String?
    var pixel: CGFloat = 6

    var body: some View {
        ZStack {
            Theme.screen
            PixelGrid(pixel: pixel)
            AsyncImage(url: imageURL.flatMap { URL(string: $0) }) { phase in
                if let image = phase.image {
                    // Multiply hides the white background that many pictures have.
                    image.resizable().scaledToFit().blendMode(.multiply)
                } else if phase.error != nil || imageURL?.isEmpty != false {
                    Image(systemName: "questionmark")
                        .font(.title2.bold())
                        .foregroundStyle(Theme.bezel.opacity(0.5))
                } else {
                    ProgressView().tint(Theme.bezel)
                }
            }
            .padding(6)
        }
        .compositingGroup()
        .environment(\.colorScheme, .light)
        .accessibilityHidden(true)
    }
}

/// The fine grid of pixels on a Digivice screen.
struct PixelGrid: View {
    let pixel: CGFloat

    var body: some View {
        Canvas { context, size in
            var grid = Path()
            for x in stride(from: 0, through: size.width, by: pixel) {
                grid.addRect(CGRect(x: x, y: 0, width: 0.5, height: size.height))
            }
            for y in stride(from: 0, through: size.height, by: pixel) {
                grid.addRect(CGRect(x: 0, y: y, width: size.width, height: 0.5))
            }
            context.fill(grid, with: .color(Theme.screenLine))
        }
    }
}
