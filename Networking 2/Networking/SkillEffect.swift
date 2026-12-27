import SwiftUI

/// What a skill looks like on screen, guessed from the words in its name and description.
enum SkillElement: CaseIterable {
    case fire, ice, lightning, water, wind, plant, dark, light, impact

    init(name: String, description: String?) {
        // The name says more than the description, so it gets checked first.
        self = Self.match(name) ?? Self.match(description ?? "") ?? .impact
    }

    private static func match(_ text: String) -> SkillElement? {
        // Checks how each word starts, so "shell" doesn't count as "hell".
        let words = text.lowercased().split { !$0.isLetter }
        return allCases.first { element in
            element.words.contains { start in words.contains { $0.hasPrefix(start) } }
        }
    }

    private var words: [String] {
        switch self {
        case .fire: ["fire", "flame", "fiery", "burn", "blaze", "heat", "inferno", "magma", "lava", "explosi", "nova", "meteor"]
        case .ice: ["freez", "frost", "snow", "blizzard", "icicle", "ice", "icy", "cold", "glaci"]
        case .lightning: ["thunder", "lightning", "electric", "volt", "spark", "plasma"]
        case .water: ["water", "aqua", "ocean", "bubble", "tidal", "torrent", "marine", "foam"]
        case .wind: ["wind", "tornado", "storm", "cyclone", "hurricane", "vacuum", "gust", "feather"]
        case .plant: ["leaf", "flower", "petal", "vine", "thorn", "poison", "spore", "pollen"]
        case .dark: ["dark", "death", "shadow", "evil", "curse", "hell", "demon", "nightmare"]
        case .light: ["light", "holy", "sacred", "heaven", "laser", "beam", "shining"]
        case .impact: []
        }
    }

    /// From the hot middle to the outer edge.
    var colors: [Color] {
        switch self {
        case .fire: [Color(hex: 0xFFF3B0), Color(hex: 0xFFB020), Color(hex: 0xF0480C)]
        case .ice: [Color(hex: 0xFFFFFF), Color(hex: 0xA8ECFF), Color(hex: 0x3FA9F5)]
        case .lightning: [Color(hex: 0xFFFFFF), Color(hex: 0xFFE94A), Color(hex: 0xF5A300)]
        case .water: [Color(hex: 0xE0FAFF), Color(hex: 0x4FC3F7), Color(hex: 0x1565D8)]
        case .wind: [Color(hex: 0xFFFFFF), Color(hex: 0xC4F5E4), Color(hex: 0x5CC9A7)]
        case .plant: [Color(hex: 0xF3FFC2), Color(hex: 0x9BE04A), Color(hex: 0x2F9E44)]
        case .dark: [Color(hex: 0xF0C6FF), Color(hex: 0xA43BE0), Color(hex: 0x5A1A9C)]
        case .light: [Color(hex: 0xFFFFFF), Color(hex: 0xFFF6C7), Color(hex: 0xFFD666)]
        case .impact: [Color(hex: 0xFFFFFF), Color(hex: 0xFFC46B), Color(hex: 0xF58A1F)]
        }
    }
}

/// The attack itself: energy gathers in front of the Digimon, then bursts out toward you.
struct SkillEffect: View {
    static let chargeTime = 0.55
    static let duration = 1.7

    let element: SkillElement
    let start: Date

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSince(start)
            Canvas { context, size in
                guard time >= 0, time < Self.duration else { return }
                context.blendMode = .plusLighter
                let center = CGPoint(x: size.width / 2, y: size.height * 0.55)
                if time < Self.chargeTime {
                    drawCharge(context, center: center, progress: time / Self.chargeTime)
                } else {
                    let progress = (time - Self.chargeTime) / (Self.duration - Self.chargeTime)
                    drawBurst(context, center: center, size: size, progress: progress)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func drawCharge(_ context: GraphicsContext, center: CGPoint, progress: Double) {
        for index in 0..<40 {
            let angle = random(index, 1) * 2 * .pi + progress * 2
            let distance = (60 + random(index, 2) * 110) * (1 - progress)
            let radius = 2 + random(index, 3) * 4
            let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            context.fill(circle(point, radius), with: .color(element.colors[index % 3].opacity(progress)))
        }
        drawBall(context, center: center, radius: 8 + 46 * progress * progress, opacity: progress)
    }

    private func drawBurst(_ context: GraphicsContext, center: CGPoint, size: CGSize, progress: Double) {
        let fade = 1 - progress
        // Fast at first and then slowing down, like a real blast.
        let reach = 1 - pow(1 - progress, 3)
        drawBall(context, center: center, radius: 54 + 230 * reach, opacity: pow(fade, 1.6))

        for index in 0..<2 {
            let ring = circle(center, (90 + Double(index) * 60) * reach * 2)
            context.stroke(ring, with: .color(element.colors[1].opacity(fade * 0.8)), lineWidth: 10 * fade)
        }

        for index in 0..<90 {
            let turn = element == .wind ? progress * 3 : 0
            let angle = random(index, 4) * 2 * .pi + turn
            let distance = (50 + random(index, 5) * size.width * 0.75) * reach
            // Pieces that end up further out have come closer to you, so they get bigger.
            let radius = (3 + random(index, 6) * 7) * (0.6 + reach * 1.4) * fade
            var point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            if element == .fire { point.y -= 50 * progress * progress }
            if element == .water || element == .ice { point.y += 70 * progress * progress }
            let color = GraphicsContext.Shading.color(element.colors[index % 3].opacity(min(1, fade * 1.5)))
            context.fill(piece(at: point, radius: radius, angle: angle + progress * 4), with: color)
        }

        if element == .lightning { drawBolts(context, center: center, size: size, progress: progress) }
    }

    private func drawBall(_ context: GraphicsContext, center: CGPoint, radius: Double, opacity: Double) {
        let colors = [element.colors[0], element.colors[1].opacity(0.85), element.colors[2].opacity(0)]
        context.fill(
            circle(center, radius),
            with: .radialGradient(
                Gradient(colors: colors.map { $0.opacity(opacity) }),
                center: center, startRadius: 0, endRadius: radius
            )
        )
    }

    private func drawBolts(_ context: GraphicsContext, center: CGPoint, size: CGSize, progress: Double) {
        guard progress < 0.75 else { return }
        // The bolts change shape a few times, slowly enough not to strobe.
        let shape = Int(progress / 0.25)
        for bolt in 0..<6 {
            let seed = bolt + shape * 10
            let angle = (Double(bolt) + random(seed, 7) * 0.8) / 6 * 2 * .pi
            var path = Path()
            path.move(to: center)
            for step in 1...7 {
                let distance = Double(step) * size.width / 12
                let jag = (random(seed * 8 + step, 8) - 0.5) * 46
                path.addLine(to: CGPoint(
                    x: center.x + cos(angle) * distance - sin(angle) * jag,
                    y: center.y + sin(angle) * distance + cos(angle) * jag
                ))
            }
            let opacity = 1 - progress
            context.stroke(path, with: .color(element.colors[1].opacity(opacity * 0.5)), lineWidth: 9)
            context.stroke(path, with: .color(element.colors[0].opacity(opacity)), lineWidth: 3)
        }
    }

    /// Ice and leaves are pointy, wind is long streaks, everything else is round.
    private func piece(at point: CGPoint, radius: Double, angle: Double) -> Path {
        let box: CGRect
        switch element {
        case .ice, .plant, .light: box = CGRect(x: -radius * 1.6, y: -radius * 0.6, width: radius * 3.2, height: radius * 1.2)
        case .wind: box = CGRect(x: -radius * 3, y: -radius * 0.25, width: radius * 6, height: radius * 0.5)
        default: return circle(point, radius)
        }
        var path = Path()
        path.move(to: CGPoint(x: box.minX, y: 0))
        path.addLine(to: CGPoint(x: 0, y: box.minY))
        path.addLine(to: CGPoint(x: box.maxX, y: 0))
        path.addLine(to: CGPoint(x: 0, y: box.maxY))
        path.closeSubpath()
        return path.applying(CGAffineTransform(translationX: point.x, y: point.y).rotated(by: angle))
    }

    private func circle(_ center: CGPoint, _ radius: Double) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    /// The same "random" number every frame, so each piece keeps to its own path.
    private func random(_ index: Int, _ salt: Int) -> Double {
        let value = sin(Double(index) * 12.9898 + Double(salt) * 78.233) * 43758.5453
        return value - value.rounded(.down)
    }
}
