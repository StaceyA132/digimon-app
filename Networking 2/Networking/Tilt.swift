import CoreMotion
import Observation

/// Reports how the phone is being tilted, from -1 to 1 in each direction.
@MainActor
@Observable
final class Tilt {
    private(set) var x = 0.0
    private(set) var y = 0.0

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var restX: Double?
    @ObservationIgnored private var restY: Double?

    func start() {
        // The simulator has no motion sensors, so there you drag the picture instead.
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1 / 60
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let gravity = motion?.gravity else { return }
            MainActor.assumeIsolated { self?.update(x: gravity.x, y: gravity.z) }
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        restX = nil
        restY = nil
    }

    private func update(x newX: Double, y newY: Double) {
        // However you hold the phone slowly becomes "straight", so the picture settles.
        let baseX = restX ?? newX
        let baseY = restY ?? newY
        restX = baseX + (newX - baseX) * 0.01
        restY = baseY + (newY - baseY) * 0.01
        x = min(max((newX - baseX) * 2.5, -1), 1)
        y = min(max((newY - baseY) * 2.5, -1), 1)
    }
}
