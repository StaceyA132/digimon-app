import SwiftUI

/// The big Digivice screen on a Digimon's page. The Digimon breathes, tilts with the phone,
/// and bounces when tapped.
struct DigimonStage: View {
    let imageURL: String?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tilt = Tilt()
    @State private var drag = CGSize.zero

    @State private var picture: DigimonPicture?
    @State private var failed = false
    @State private var taps = 0

    var body: some View {
        ZStack {
            screen
            if let picture, picture.popsOut { digimon(picture).padding(4) }
        }
        .frame(height: 304)
        .rotation3DEffect(.degrees(tiltX * 12), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .rotation3DEffect(.degrees(-tiltY * 12), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
        .animation(.spring(duration: 0.4), value: drag)
        .overlay { StageTouches(drag: $drag) { taps += 1 } }
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
        .task { await appear() }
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
                .fill(Theme.bezel.opacity(0.28))
                .frame(width: 170, height: 22)
                .blur(radius: 6)
                .offset(x: -tiltX * 10, y: 118)
                .opacity(picture == nil ? 0 : 1)
            if let picture {
                if !picture.popsOut { digimon(picture).padding(14) }
            } else if failed {
                Image(systemName: "questionmark")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.bezel.opacity(0.5))
            } else {
                ProgressView().tint(Theme.bezel)
            }
        }
        .compositingGroup()
        .clipShape(.rect(cornerRadius: 16))
        .padding(12)
        .background(Theme.bezel, in: .rect(cornerRadius: 28))
        .environment(\.colorScheme, .light)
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
            // Moving further than the screen behind it is what makes it look closer to you.
            .offset(x: tiltX * 16, y: tiltY * 16)
    }

    @ViewBuilder private func drawing(_ picture: DigimonPicture) -> some View {
        let image = Image(uiImage: picture.image).resizable().interpolation(picture.resizing)
        if picture.popsOut {
            image.scaledToFit()
                .shadow(color: Theme.bezel.opacity(0.35), radius: 6, x: -tiltX * 12, y: 8 - tiltY * 8)
        } else {
            image.scaledToFit()
        }
    }

    private func appear() async {
        guard picture == nil else { return }
        picture = await DigimonPicture.load(imageURL)
        // If you left partway through, a missing picture loads again when you come back.
        guard picture != nil || !Task.isCancelled else { return }
        failed = picture == nil
    }

    private struct Pose {
        var width = 1.0
        var height = 1.0
        var y = 0.0
    }
}

/// Taps and sideways drags on the picture. Drags up and down are left alone so the page still scrolls,
/// which SwiftUI's own drag gesture can't do.
private struct StageTouches: UIViewRepresentable {
    @Binding var drag: CGSize
    let onTap: () -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.panned))
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped)))
        return view
    }

    func updateUIView(_ view: UIView, context: Context) { context.coordinator.parent = self }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: StageTouches
        init(parent: StageTouches) { self.parent = parent }

        @objc func tapped() { parent.onTap() }

        @objc func panned(_ pan: UIPanGestureRecognizer) {
            let isDragging = pan.state == .began || pan.state == .changed
            let distance = pan.translation(in: nil)
            parent.drag = isDragging ? CGSize(width: distance.x, height: distance.y) : .zero
        }

        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let pan = gesture as? UIPanGestureRecognizer else { return true }
            let speed = pan.velocity(in: nil)
            return abs(speed.x) > abs(speed.y)
        }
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
