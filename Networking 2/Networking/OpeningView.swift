import SwiftUI

/// The opening screen: a Digivice switches on, with an egg about to hatch.
struct OpeningView: View {
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isOn = false
    @State private var wobbles = 0

    var body: some View {
        VStack(spacing: 34) {
            VStack(spacing: 16) {
                PixelEgg()
                    .frame(width: 168, height: 168)
                    .keyframeAnimator(initialValue: 0.0, trigger: wobbles) { egg, angle in
                        egg.rotationEffect(.degrees(angle), anchor: .bottom)
                    } keyframes: { _ in
                        CubicKeyframe(-9, duration: 0.1)
                        CubicKeyframe(9, duration: 0.14)
                        CubicKeyframe(-6, duration: 0.12)
                        CubicKeyframe(0, duration: 0.12)
                    }
                Text("LOADING...")
                    .font(Theme.pixel(20, relativeTo: .headline))
                    .foregroundStyle(Theme.bezel)
            }
            .opacity(isOn ? 1 : 0)
            .frame(maxWidth: .infinity)
            .frame(height: 280)
            .background {
                Theme.screen
                PixelGrid(pixel: 8)
            }
            .clipShape(.rect(cornerRadius: 18))
            .padding(14)
            .background(Theme.bezel, in: .rect(cornerRadius: 30))

            HStack(spacing: 26) {
                ForEach(0..<3, id: \.self) { _ in DigiviceButton().frame(width: 56, height: 56) }
            }
            .padding(.bottom, 8)

            VStack(spacing: 6) {
                Text("Digimon").font(Theme.display(48, relativeTo: .largeTitle))
                Text("デジモン").font(Theme.pixel(24, relativeTo: .title2))
            }
            .foregroundStyle(.white)
        }
        .frame(maxWidth: 340)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.shell.ignoresSafeArea())
        .contentShape(.rect)
        .onTapGesture(perform: onFinish)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Digimon is loading")
        .task {
            withAnimation(.easeOut(duration: 0.3)) { isOn = true }
            for _ in 0..<2 {
                try? await Task.sleep(for: .seconds(0.6))
                if !reduceMotion { wobbles += 1 }
            }
            try? await Task.sleep(for: .seconds(0.7))
            if !Task.isCancelled { onFinish() }
        }
    }
}

/// One of the Digivice's round orange buttons.
struct DigiviceButton: View {
    var symbol: String?

    var body: some View {
        ZStack {
            Circle().fill(Theme.orangeEdge)
            Circle().fill(Theme.orange).padding(.bottom, 5)
            if let symbol {
                Image(systemName: symbol)
                    .font(.title3.bold())
                    .foregroundStyle(Theme.bezel)
                    .padding(.bottom, 5)
            }
        }
    }
}

/// An egg drawn one square at a time: # is the outline, o the shell and b a spot.
struct PixelEgg: View {
    private static let rows = [
        ".....####.....", "....#oooo#....", "...#oobboo#...", "..#ooobbooo#..", "..#oooooooo#..",
        ".#obboooooob#.", ".#obboooobbb#.", "#oooooooobboo#", "#oooobboooooo#", "#ooobbbbooooo#",
        "#bboobboooboo#", ".#bboooooobb#.", "..#oooooooo#..", "...########..."
    ]

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height) / CGFloat(Self.rows.count)
            for (y, row) in Self.rows.enumerated() {
                for (x, letter) in row.enumerated() {
                    let color: Color
                    switch letter {
                    case "#": color = Theme.bezel
                    case "o": color = Color(hex: 0xF4F7E6)
                    case "b": color = Theme.orange
                    default: continue
                    }
                    // Slightly too big, so no gaps show between the squares.
                    let square = CGRect(x: CGFloat(x) * side, y: CGFloat(y) * side, width: side + 0.5, height: side + 0.5)
                    context.fill(Path(square), with: .color(color))
                }
            }
        }
    }
}
