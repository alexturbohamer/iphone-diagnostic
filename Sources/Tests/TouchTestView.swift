import SwiftUI

/// UIView, отслеживающий касания по сетке и максимум одновременных касаний.
final class TouchGridUIView: UIView {
    var cols = 6
    var rows = 10
    private(set) var touchedCells = Set<Int>()
    private(set) var maxTouches = 0
    var onUpdate: ((Int, Int) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isMultipleTouchEnabled = true
        backgroundColor = .black
    }
    required init?(coder: NSCoder) { fatalError() }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { handle(event) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { handle(event) }

    private func handle(_ event: UIEvent?) {
        let all = event?.allTouches ?? []
        maxTouches = max(maxTouches, all.count)
        let w = bounds.width / CGFloat(cols)
        let h = bounds.height / CGFloat(rows)
        for t in all {
            let p = t.location(in: self)
            let c = Int(p.x / w), r = Int(p.y / h)
            if c >= 0, c < cols, r >= 0, r < rows {
                touchedCells.insert(r * cols + c)
            }
        }
        setNeedsDisplay()
        onUpdate?(touchedCells.count, maxTouches)
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let w = bounds.width / CGFloat(cols)
        let h = bounds.height / CGFloat(rows)
        for r in 0..<rows {
            for c in 0..<cols {
                let idx = r * cols + c
                let cell = CGRect(x: CGFloat(c) * w, y: CGFloat(r) * h, width: w, height: h)
                ctx.setFillColor(touchedCells.contains(idx)
                                 ? UIColor.systemGreen.cgColor
                                 : UIColor(white: 0.1, alpha: 1).cgColor)
                ctx.fill(cell.insetBy(dx: 0.5, dy: 0.5))
            }
        }
    }
}

struct TouchGrid: UIViewRepresentable {
    @Binding var touchedCount: Int
    @Binding var maxTouches: Int
    let total: Int

    func makeUIView(context: Context) -> TouchGridUIView {
        let v = TouchGridUIView()
        v.onUpdate = { t, m in
            DispatchQueue.main.async { touchedCount = t; maxTouches = m }
        }
        return v
    }
    func updateUIView(_ uiView: TouchGridUIView, context: Context) {}
}

struct TouchTestView: View {
    let onDone: (TestStatus, String) -> Void
    @State private var touchedCount = 0
    @State private var maxTouches = 0
    private let cols = 6, rows = 10
    private var total: Int { cols * rows }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TouchGrid(touchedCount: $touchedCount, maxTouches: $maxTouches, total: total)
                .ignoresSafeArea()

            VStack {
                TestTopBar(title: "Тач: \(touchedCount)/\(total) · пальцев: \(maxTouches)") {
                    onDone(.skip, "Пропущен")
                }
                Spacer()
                Text("Проведи по всему экрану. Приложи 5 пальцев для multitouch.")
                    .font(.footnote).foregroundColor(.white.opacity(0.7))
                    .padding(8).background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 8)
                PassFailBar(onPass: { finish(.pass) }, onFail: { finish(.fail) })
                    .padding(.bottom, 12)
            }
        }
    }

    private func finish(_ status: TestStatus) {
        let missed = total - touchedCount
        let note = "Покрыто \(touchedCount)/\(total)" +
                   (missed > 0 ? ", пропущено \(missed)" : "") +
                   ", multitouch до \(maxTouches)"
        onDone(status, note)
    }
}
