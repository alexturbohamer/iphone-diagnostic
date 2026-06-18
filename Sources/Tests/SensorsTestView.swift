import SwiftUI
import CoreMotion

final class MotionManager: ObservableObject {
    private let manager = CMMotionManager()
    @Published var roll: Double = 0      // наклон влево/вправо
    @Published var pitch: Double = 0     // вперёд/назад
    @Published var ax: Double = 0
    @Published var ay: Double = 0
    @Published var az: Double = 0
    @Published var available = true

    func start() {
        guard manager.isDeviceMotionAvailable else { available = false; return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let m = motion else { return }
            self.roll = m.attitude.roll
            self.pitch = m.attitude.pitch
            self.ax = m.userAcceleration.x + m.gravity.x
            self.ay = m.userAcceleration.y + m.gravity.y
            self.az = m.userAcceleration.z + m.gravity.z
        }
    }

    func stop() { manager.stopDeviceMotionUpdates() }
}

struct SensorsTestView: View {
    let onDone: (TestStatus, String) -> Void
    @StateObject private var motion = MotionManager()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                TestTopBar(title: "Датчики движения") { motion.stop(); onDone(.skip, "Пропущен") }

                if !motion.available {
                    Spacer()
                    Text("Датчики недоступны на этом устройстве")
                        .foregroundColor(.red)
                    Spacer()
                } else {
                    Spacer()
                    Text("Наклоняй телефон — шарик двигается")
                        .font(.footnote).foregroundColor(.secondary)

                    GeometryReader { geo in
                        let size = min(geo.size.width, geo.size.height) * 0.8
                        ZStack {
                            Circle()
                                .fill(Color(white: 0.1))
                                .overlay(Circle().stroke(Color.gray.opacity(0.4), lineWidth: 2))
                            Circle()
                                .fill(Color.blue)
                                .frame(width: 40, height: 40)
                                .shadow(color: .blue, radius: 12)
                                .offset(x: clamp(motion.roll) * size / 2.5,
                                        y: clamp(motion.pitch) * size / 2.5)
                                .animation(.linear(duration: 0.05), value: motion.roll)
                        }
                        .frame(width: size, height: size)
                        .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    }

                    valuesPanel

                    Spacer()
                    PassFailBar(onPass: { motion.stop(); onDone(.pass, "Датчики реагируют") },
                                onFail: { motion.stop(); onDone(.fail, "Датчики не реагируют") })
                        .padding(.bottom, 12)
                }
            }
        }
        .onAppear { motion.start() }
        .onDisappear { motion.stop() }
    }

    private var valuesPanel: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(String(format: "roll:  %.2f°", motion.roll * 180 / .pi))
            Text(String(format: "pitch: %.2f°", motion.pitch * 180 / .pi))
            Text(String(format: "ax:%.2f  ay:%.2f  az:%.2f", motion.ax, motion.ay, motion.az))
        }
        .font(.system(.footnote, design: .monospaced))
        .foregroundColor(.white)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 24)
    }

    private func clamp(_ v: Double) -> CGFloat {
        CGFloat(max(-1, min(1, v)))
    }
}
