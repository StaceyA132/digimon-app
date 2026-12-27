import SwiftUI

/// A skill the Digimon was asked to use. The number makes using the same skill twice count as new.
struct SkillMove: Equatable {
    let name: String
    let element: SkillElement
    let number: Int
}

/// The big Digivice screen on a Digimon's page. The Digimon breathes, tilts with the phone,
/// bounces when tapped, uses skills, and can evolve from the Digimon you came from.
struct DigimonStage: View {
    let imageURL: String?
    let previousImageURL: String?
    let move: SkillMove?
    @Binding var isRevealed: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tilt = Tilt()
    @GestureState private var drag = CGSize.zero

    @State private var picture: DigimonPicture?
    @State private var failed = false
    @State private var glow = 0.0
    @State private var spin = 0.0
    @State private var size = 1.0
    @State private var taps = 0
    @State private var evolutions = 0
    @State private var darkness = 0.0
    @State private var attack: Attack?
    @State private var caption: String?

    var body: some View {
        ZStack {
            screen
            if let picture, picture.isCutOut { digimon(picture).padding(4) }
            if let attack {
                SkillEffect(element: attack.element, start: attack.start)
                    .clipShape(.rect(cornerRadius: 16))
                    .padding(12)
            }
            if let caption { skillName(caption) }
        }
        .frame(height: 304)
        .rotation3DEffect(.degrees(tiltX * 12), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .rotation3DEffect(.degrees(-tiltY * 12), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
        .animation(.spring(duration: 0.4), value: drag)
        .contentShape(.rect)
        .onTapGesture { taps += 1 }
        .simultaneousGesture(
            DragGesture(minimumDistance: 12).updating($drag) { value, state, _ in state = value.translation }
        )
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .sensoryFeedback(.success, trigger: evolutions)
        .sensoryFeedback(.impact(weight: .heavy), trigger: move)
        .task { await appear() }
        .task(id: move) { await showMove() }
        .onAppear { if !reduceMotion { tilt.start() } }
        .onDisappear { tilt.stop() }
        .accessibilityHidden(true)
    }

    private var tiltX: Double {
        reduceMotion ? 0 : min(max(tilt.x + drag.width / 140, -1), 1)
    }

    private var tiltY: Double {
        reduceMotion ? 0 : min(max(tilt.y + drag.height / 140, -1), 1)
    }

    // MARK: - Layers

    private var screen: some View {
        ZStack {
            Theme.screen
            PixelGrid(pixel: 8)
            Ellipse()
                .fill(Theme.bezel.opacity(0.28 * (1 - glow)))
                .frame(width: 170, height: 22)
                .blur(radius: 6)
                .offset(x: -tiltX * 10, y: 118)
                .opacity(picture == nil ? 0 : 1)
            if let picture {
                if !picture.isCutOut { digimon(picture).padding(14) }
            } else if failed {
                Image(systemName: "questionmark")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.bezel.opacity(0.5))
            } else {
                ProgressView().tint(Theme.bezel)
            }
            EvolutionLight(progress: glow)
            // The screen goes dark during a skill, so the attack stands out.
            Color(hex: 0x0A1020).opacity(darkness * 0.8)
        }
        .compositingGroup()
        .clipShape(.rect(cornerRadius: 16))
        .padding(12)
        .background(Theme.bezel, in: .rect(cornerRadius: 28))
        .environment(\.colorScheme, .light)
    }

    private func skillName(_ name: String) -> some View {
        Text(name)
            .font(.system(.headline, design: .monospaced, weight: .bold))
            .foregroundStyle(Theme.screen)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Theme.bezel, in: .rect(cornerRadius: 6))
            .padding(22)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .transition(.opacity)
    }

    private func digimon(_ picture: DigimonPicture) -> some View {
        drawing(picture)
            .modifier(Breathing(isOn: !reduceMotion))
            .keyframeAnimator(initialValue: Pose(), trigger: taps) { view, pose in
                view.scaleEffect(x: pose.width, y: pose.height, anchor: .bottom).offset(y: pose.y)
            } keyframes: { _ in
                KeyframeTrack(\.width) {
                    CubicKeyframe(1.08, duration: 0.12)
                    CubicKeyframe(0.95, duration: 0.18)
                    SpringKeyframe(1, duration: 0.4)
                }
                KeyframeTrack(\.height) {
                    CubicKeyframe(0.88, duration: 0.12)
                    CubicKeyframe(1.06, duration: 0.18)
                    SpringKeyframe(1, duration: 0.4)
                }
                KeyframeTrack(\.y) {
                    CubicKeyframe(0, duration: 0.12)
                    CubicKeyframe(-26, duration: 0.18)
                    SpringKeyframe(0, duration: 0.4, spring: .bouncy)
                }
            }
            .keyframeAnimator(initialValue: Pose(), trigger: move) { view, pose in
                view.scaleEffect(pose.width).offset(x: pose.x)
            } keyframes: { _ in
                KeyframeTrack(\.width) {
                    CubicKeyframe(0.85, duration: SkillEffect.chargeTime)
                    CubicKeyframe(1.25, duration: 0.12)
                    LinearKeyframe(1.25, duration: 0.35)
                    SpringKeyframe(1, duration: 0.5)
                }
                KeyframeTrack(\.x) {
                    LinearKeyframe(0, duration: SkillEffect.chargeTime)
                    CubicKeyframe(reduceMotion ? 0 : -9, duration: 0.07)
                    CubicKeyframe(reduceMotion ? 0 : 9, duration: 0.07)
                    CubicKeyframe(reduceMotion ? 0 : -6, duration: 0.07)
                    CubicKeyframe(reduceMotion ? 0 : 6, duration: 0.07)
                    CubicKeyframe(0, duration: 0.1)
                }
            }
            .scaleEffect(size)
            .rotation3DEffect(.degrees(spin), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            // Moving further than the screen behind it is what makes it look closer to you.
            .offset(x: tiltX * 16, y: tiltY * 16)
    }

    @ViewBuilder private func drawing(_ picture: DigimonPicture) -> some View {
        let image = Image(uiImage: picture.image).resizable()
        if picture.isCutOut {
            image.scaledToFit()
                .overlay {
                    // A white shape of the Digimon, like the evolution scenes in the show.
                    image.renderingMode(.template).scaledToFit()
                        .foregroundStyle(.white)
                        .opacity(glow)
                }
                .shadow(color: Theme.bezel.opacity(0.35), radius: 6, x: -tiltX * 12, y: 8 - tiltY * 8)
        } else {
            // Multiply hides the white background that many pictures have.
            image.scaledToFit().brightness(glow).blendMode(.multiply)
        }
    }

    // MARK: - Animations

    private func appear() async {
        guard picture == nil else { return }
        async let next = DigimonPicture.load(imageURL)
        if let previousImageURL, let previous = await DigimonPicture.load(previousImageURL) {
            picture = previous
            if let evolved = await next {
                await evolve(into: evolved)
            } else {
                picture = nil
            }
        } else {
            picture = await next
        }
        guard !Task.isCancelled else { return }
        failed = picture == nil
        withAnimation(.easeOut(duration: 0.3)) { isRevealed = true }
    }

    private func evolve(into evolved: DigimonPicture) async {
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.5)) { glow = 1 }
            try? await Task.sleep(for: .seconds(0.5))
            picture = evolved
            withAnimation(.easeInOut(duration: 0.5)) { glow = 0 }
            return
        }
        try? await Task.sleep(for: .seconds(0.45))
        withAnimation(.easeIn(duration: 1.2)) {
            glow = 1
            spin = 1080
            size = 0.75
        }
        try? await Task.sleep(for: .seconds(1.2))
        picture = evolved
        evolutions += 1
        withAnimation(.easeOut(duration: 0.9)) {
            glow = 0
            spin = 1440
        }
        withAnimation(.spring(duration: 0.9, bounce: 0.5)) { size = 1 }
        try? await Task.sleep(for: .seconds(0.5))
    }

    private func showMove() async {
        guard let move else { return }
        attack = nil
        withAnimation(.easeOut(duration: 0.2)) {
            caption = move.name
            darkness = 1
        }
        if !reduceMotion { attack = Attack(element: move.element, start: .now) }
        try? await Task.sleep(for: .seconds(SkillEffect.duration - 0.3))
        // If another skill was tapped, its own turn takes over from here.
        guard !Task.isCancelled else { return }
        withAnimation(.easeOut(duration: 0.5)) { darkness = 0 }
        try? await Task.sleep(for: .seconds(0.6))
        guard !Task.isCancelled else { return }
        attack = nil
        withAnimation { caption = nil }
    }

    private struct Attack {
        let element: SkillElement
        let start: Date
    }

    private struct Pose {
        var width = 1.0
        var height = 1.0
        var x = 0.0
        var y = 0.0
    }
}

/// A slow rise and fall, so the Digimon looks alive while it waits.
private struct Breathing: ViewModifier {
    let isOn: Bool

    func body(content: Content) -> some View {
        if isOn {
            content.phaseAnimator([false, true]) { view, inhaled in
                view.scaleEffect(x: inhaled ? 0.992 : 1, y: inhaled ? 1.025 : 1, anchor: .bottom)
            } animation: { _ in .easeInOut(duration: 1.6) }
        } else {
            content
        }
    }
}

/// Light that fills the screen, with rings closing in, while a Digimon evolves.
private struct EvolutionLight: View, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [.white, .white.opacity(0)],
                center: .center, startRadius: 0, endRadius: 40 + 260 * progress
            )
            .opacity(progress)
            ForEach(0..<3, id: \.self) { ring in
                Circle()
                    .stroke(ring.isMultiple(of: 2) ? Theme.orange : Color(hex: 0x1C5FB8), lineWidth: 5)
                    .frame(width: 120, height: 120)
                    .scaleEffect(3.2 - 2.6 * progress + Double(ring) * 0.45)
                    .opacity(progress * 0.9)
            }
        }
        .allowsHitTesting(false)
    }
}
