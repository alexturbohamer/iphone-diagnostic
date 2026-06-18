import SwiftUI

struct DisplayTestView: View {
    let onDone: (TestStatus, String) -> Void

    private let colors: [(String, Color)] = [
        ("Чёрный", .black),
        ("Белый", .white),
        ("Красный", .red),
        ("Зелёный", .green),
        ("Синий", .blue),
        ("Серый 50%", Color(white: 0.5)),
    ]
    @State private var idx = 0

    var body: some View {
        ZStack {
            colors[idx].1.ignoresSafeArea()

            VStack {
                TestTopBar(title: "\(idx + 1)/\(colors.count) · \(colors[idx].0)") {
                    onDone(.skip, "Пропущен")
                }
                Spacer()
                Text("Свайпай для смены цвета. Ищи битые пиксели, засветы, пятна.")
                    .font(.caption).foregroundColor(.gray)
                    .padding(8).background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 8)
                PassFailBar(onPass: { onDone(.pass, "Проверено \(colors.count) цветов") },
                            onFail: { onDone(.fail, "Дефекты дисплея") })
                    .padding(.bottom, 12)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { v in
                    if v.translation.width < 0 { next() }
                    else if v.translation.width > 0 { prev() }
                }
        )
    }

    private func next() { idx = (idx + 1) % colors.count }
    private func prev() { idx = (idx - 1 + colors.count) % colors.count }
}
