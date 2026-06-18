import SwiftUI

/// Верхняя плашка теста: кнопка «назад» (skip) + заголовок.
struct TestTopBar: View {
    let title: String
    let onBack: () -> Void

    var body: some View {
        HStack {
            Button(action: onBack) {
                Label("Назад", systemImage: "xmark")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
            }
            Spacer()
            Text(title)
                .font(.subheadline.bold())
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
        }
        .foregroundColor(.white)
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }
}

/// Нижняя панель PASS / FAIL.
struct PassFailBar: View {
    var passTitle: String = "PASS"
    var failTitle: String = "FAIL"
    let onPass: () -> Void
    let onFail: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onFail) {
                Label(failTitle, systemImage: "xmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(BigButton(color: .red))

            Button(action: onPass) {
                Label(passTitle, systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(BigButton(color: .green))
        }
        .padding(.horizontal, 16)
    }
}

struct BigButton: ButtonStyle {
    var color: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundColor(.white)
            .padding(.vertical, 14)
            .background(color.opacity(configuration.isPressed ? 0.7 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

/// Прогресс-точки по шагам (для камер/микрофонов).
struct StepDots: View {
    let total: Int
    let current: Int
    let statuses: [TestStatus]   // длиной total

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(color(for: i))
                    .frame(width: 30, height: 6)
                    .overlay(
                        Capsule().stroke(Color.white, lineWidth: i == current ? 2 : 0)
                            .padding(-2)
                    )
            }
        }
    }

    private func color(for i: Int) -> Color {
        guard i < statuses.count else { return .gray.opacity(0.4) }
        switch statuses[i] {
        case .pass: return .green
        case .fail: return .red
        default:    return .white.opacity(0.25)
        }
    }
}
