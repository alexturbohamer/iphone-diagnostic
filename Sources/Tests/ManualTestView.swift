import SwiftUI
import AVFoundation
import CoreHaptics
import LocalAuthentication
import UIKit

struct ManualTestView: View {
    let onDone: (TestStatus, String) -> Void

    @State private var vibro: Bool? = nil
    @State private var buttons: Bool? = nil
    @State private var faceIDResult: String = ""
    @State private var serial: String = ""
    @State private var hapticEngine: CHHapticEngine?

    private var biometryName: String {
        let ctx = LAContext()
        _ = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch ctx.biometryType {
        case .faceID:  return "Face ID"
        case .touchID: return "Touch ID"
        default:       return "биометрия недоступна"
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                TestTopBar(title: "Прочее") { onDone(.skip, "Пропущен") }

                ScrollView {
                    VStack(spacing: 14) {
                        // Вибрация — нативно реально срабатывает
                        card(title: "Вибрация") {
                            Text("Нажми — устройство должно завибрировать.")
                                .font(.caption).foregroundColor(.secondary)
                            Button {
                                triggerVibration()
                            } label: {
                                Label("Вибрация", systemImage: "iphone.radiowaves.left.and.right")
                                    .frame(maxWidth: .infinity)
                            }.buttonStyle(BigButton(color: .blue))
                            choiceRow(value: $vibro)
                        }

                        // Face ID / Touch ID — реальная проверка
                        card(title: biometryName) {
                            Text("Запусти проверку — поднеси лицо / палец.")
                                .font(.caption).foregroundColor(.secondary)
                            Button {
                                checkBiometry()
                            } label: {
                                Label("Проверить", systemImage: "faceid")
                                    .frame(maxWidth: .infinity)
                            }.buttonStyle(BigButton(color: .blue))
                            if !faceIDResult.isEmpty {
                                Text(faceIDResult).font(.caption.bold())
                                    .foregroundColor(faceIDResult.contains("✓") ? .green : .red)
                            }
                        }

                        // Кнопки
                        card(title: "Физические кнопки") {
                            Text("Нажми питание и обе кнопки громкости.")
                                .font(.caption).foregroundColor(.secondary)
                            choiceRow(value: $buttons)
                        }

                        // Инфо об устройстве + серийник
                        card(title: "Информация") {
                            infoRow("Модель", UIDevice.current.modelIdentifier)
                            infoRow("iOS", UIDevice.current.systemVersion)
                            infoRow("Заряд", batteryString)
                            Text("Battery Health недоступен через API — смотри Настройки → Аккумулятор")
                                .font(.caption2).foregroundColor(.secondary)
                            TextField("Серийный номер (вручную)", text: $serial)
                                .textFieldStyle(.roundedBorder)
                                .foregroundColor(.black)
                        }
                    }
                    .padding(16)
                }

                PassFailBar(onPass: { onDone(.pass, summary) },
                            onFail: { onDone(.fail, summary) })
                    .padding(.bottom, 12)
            }
        }
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true }
    }

    // MARK: - Components

    private func card<Content: View>(title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).foregroundColor(.white)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func choiceRow(value: Binding<Bool?>) -> some View {
        HStack(spacing: 8) {
            Button { value.wrappedValue = true } label: {
                Label("Работает", systemImage: "checkmark").frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).tint(value.wrappedValue == true ? .green : .gray)
            Button { value.wrappedValue = false } label: {
                Label("Нет", systemImage: "xmark").frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).tint(value.wrappedValue == false ? .red : .gray)
        }
    }

    private func infoRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).foregroundColor(.secondary)
            Spacer()
            Text(v).foregroundColor(.white)
        }.font(.system(.footnote, design: .monospaced))
    }

    private var batteryString: String {
        let lvl = UIDevice.current.batteryLevel
        return lvl < 0 ? "н/д" : "\(Int(lvl * 100))%"
    }

    // MARK: - Actions

    private func triggerVibration() {
        // Сначала пробуем CoreHaptics, иначе системную вибрацию
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            do {
                let engine = try CHHapticEngine()
                try engine.start()
                let event = CHHapticEvent(eventType: .hapticTransient,
                                          parameters: [
                                            .init(parameterID: .hapticIntensity, value: 1),
                                            .init(parameterID: .hapticSharpness, value: 1)
                                          ], relativeTime: 0)
                let pattern = try CHHapticPattern(events: [event], parameters: [])
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: 0)
                hapticEngine = engine
            } catch {
                AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
            }
        } else {
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        }
    }

    private func checkBiometry() {
        let ctx = LAContext()
        var error: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            faceIDResult = "✗ Недоступно: \(error?.localizedDescription ?? "—")"
            return
        }
        ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,
                           localizedReason: "Проверка биометрии") { success, err in
            DispatchQueue.main.async {
                faceIDResult = success ? "✓ \(biometryName) работает"
                                       : "✗ Ошибка: \(err?.localizedDescription ?? "—")"
            }
        }
    }

    private var summary: String {
        var parts: [String] = []
        if let v = vibro { parts.append("Вибро:\(v ? "✓" : "✗")") }
        if !faceIDResult.isEmpty { parts.append("Биометрия:\(faceIDResult.contains("✓") ? "✓" : "✗")") }
        if let b = buttons { parts.append("Кнопки:\(b ? "✓" : "✗")") }
        if !serial.isEmpty { parts.append("SN:\(serial)") }
        return parts.isEmpty ? "Проверено вручную" : parts.joined(separator: ", ")
    }
}
