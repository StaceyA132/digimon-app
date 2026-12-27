import SwiftUI

/// Who is evolving into whom.
struct Evolution: Hashable {
    let fromName: String
    let fromImageURL: String?
    let toName: String
    let toImageURL: String?
}

/// The full-screen evolution: the Digimon spins into white light and comes out as the next one.
/// Tap to skip it.
struct EvolutionScene: View {
    let evolution: Evolution
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var picture: DigimonPicture?
    @State private var name = ""
    @State private var glow = 0.0
    @State private var spin = 0.0
    @State private var size = 1.0
    @State private var evolutions = 0

    var body: some View {
        ZStack {
            Theme.night.ignoresSafeArea()
            EvolutionLight(progress: glow).ignoresSafeArea()
            if let picture {
                drawing(picture)
                    // A new picture appears at once. Without this the old one slowly fades into it.
                    .id(ObjectIdentifier(picture.image))
                    .transition(.identity)
                    .frame(width: 230, height: 230)
                    .scaleEffect(size)
                    .rotation3DEffect(.degrees(spin), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            }
        }
        .overlay(alignment: .bottom) {
            VStack(spacing: 6) {
                Text("EVOLUTION").font(Theme.pixel(22, relativeTo: .title3))
                Text(name)
                    .font(Theme.display(30, relativeTo: .title))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.bottom, 56)
        }
        .contentShape(.rect)
        .onTapGesture(perform: onFinish)
        .sensoryFeedback(.success, trigger: evolutions)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(evolution.fromName) is evolving into \(evolution.toName)")
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Skips the animation")
        .task { await play() }
    }

    @ViewBuilder private func drawing(_ picture: DigimonPicture) -> some View {
        let image = Image(uiImage: picture.image).resizable().interpolation(picture.resizing)
        if picture.isCutOut {
            image.scaledToFit().overlay {
                // A white shape of the Digimon, like the evolution scenes in the show.
                image.renderingMode(.template).scaledToFit().foregroundStyle(.white).opacity(glow)
            }
        } else {
            image.scaledToFit().brightness(glow)
        }
    }

    private func play() async {
        name = evolution.fromName
        async let next = DigimonPicture.load(evolution.toImageURL)
        picture = await DigimonPicture.load(evolution.fromImageURL)
        guard let evolved = await next, picture != nil else {
            if !Task.isCancelled { onFinish() }
            return
        }
        try? await Task.sleep(for: .seconds(0.5))
        withAnimation(.easeIn(duration: 1.3)) {
            glow = 1
            if !reduceMotion {
                spin = 1080
                size = 0.75
            }
        }
        try? await Task.sleep(for: .seconds(1.3))
        picture = evolved
        name = evolution.toName
        evolutions += 1
        // The new picture needs a moment to appear before the light fades.
        try? await Task.sleep(for: .seconds(0.05))
        withAnimation(.easeOut(duration: 0.9)) {
            glow = 0
            if !reduceMotion { spin = 1440 }
        }
        withAnimation(.spring(duration: 0.9, bounce: 0.5)) { size = 1 }
        try? await Task.sleep(for: .seconds(1.5))
        if !Task.isCancelled { onFinish() }
    }
}

/// The Digivice screen the Digimon stands on, the light that swallows it, and rings closing in.
private struct EvolutionLight: View, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [Color(hex: 0xBCD4FF), Theme.cobalt, Theme.cobalt.opacity(0)],
                center: .center, startRadius: 40, endRadius: 170 + 330 * progress
            )
            Circle().fill(Theme.screen).frame(width: 300, height: 300).opacity(1 - progress)
            PixelGrid(pixel: 8).frame(width: 300, height: 300).clipShape(.circle).opacity(1 - progress)
            ForEach(0..<3, id: \.self) { ring in
                let step = Double(ring)
                let color: Color = ring == 1 ? .white : Theme.orange
                Circle()
                    .stroke(color, lineWidth: 6)
                    .frame(width: 300, height: 300)
                    .scaleEffect(1 + step * (0.35 + (1 - progress) * 0.25))
                    .opacity(1 - step * 0.3)
            }
        }
        // Rings bigger than the phone must not make the whole scene bigger.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .allowsHitTesting(false)
    }
}
