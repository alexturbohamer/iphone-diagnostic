import SwiftUI

enum TestStatus: String, Codable {
    case pending, pass, fail, skip

    var label: String {
        switch self {
        case .pending: return "—"
        case .pass:    return "PASS"
        case .fail:    return "FAIL"
        case .skip:    return "SKIP"
        }
    }

    var color: Color {
        switch self {
        case .pending: return .gray
        case .pass:    return .green
        case .fail:    return .red
        case .skip:    return .secondary
        }
    }
}

struct TestResult: Codable, Identifiable {
    var id: String { testId }
    let testId: String
    var status: TestStatus
    var note: String
    var timestamp: Date
}

struct TestDef: Identifiable {
    let id: String
    let name: String
    let desc: String
    let icon: String
}

let allTests: [TestDef] = [
    .init(id: "touch",    name: "Тач-скрин",        desc: "Сетка касаний + multitouch",       icon: "hand.point.up.left.fill"),
    .init(id: "display",  name: "Дисплей",          desc: "Цветовая заливка, битые пиксели",  icon: "rectangle.fill"),
    .init(id: "speaker",  name: "Динамик",          desc: "Тоны 200 / 1000 / 8000 Гц + стерео", icon: "speaker.wave.3.fill"),
    .init(id: "mic",      name: "Микрофоны",        desc: "Нижний / верхний / задний — раздельно", icon: "mic.fill"),
    .init(id: "camera",   name: "Камеры",           desc: "Каждый объектив отдельно",         icon: "camera.fill"),
    .init(id: "sensors",  name: "Датчики движения", desc: "Гироскоп / акселерометр",          icon: "gyroscope"),
    .init(id: "manual",   name: "Прочее",           desc: "Вибро, Face ID, кнопки, инфо",     icon: "checklist"),
]

final class DiagnosticState: ObservableObject {
    @Published var results: [String: TestResult] = [:]
    let startTime = Date()

    func set(_ id: String, _ status: TestStatus, note: String = "") {
        results[id] = TestResult(testId: id, status: status, note: note, timestamp: Date())
    }

    func status(_ id: String) -> TestStatus {
        results[id]?.status ?? .pending
    }

    func note(_ id: String) -> String {
        results[id]?.note ?? ""
    }

    var doneCount: Int {
        allTests.filter { status($0.id) != .pending }.count
    }

    var passCount: Int {
        allTests.filter { status($0.id) == .pass }.count
    }

    var failCount: Int {
        allTests.filter { status($0.id) == .fail }.count
    }

    /// JSON-отчёт для экспорта/шаринга.
    func reportJSON() -> String {
        let df = ISO8601DateFormatter()
        var items: [[String: Any]] = []
        for t in allTests {
            items.append([
                "id": t.id,
                "name": t.name,
                "status": status(t.id).rawValue,
                "note": note(t.id)
            ])
        }
        let payload: [String: Any] = [
            "app": "iPhone Diagnostic (iOS native)",
            "version": "1.0",
            "date": df.string(from: Date()),
            "device": UIDevice.current.modelIdentifier,
            "model": UIDevice.current.model,
            "systemVersion": UIDevice.current.systemVersion,
            "durationSec": Int(Date().timeIntervalSince(startTime)),
            "results": items
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload,
                                                     options: [.prettyPrinted, .sortedKeys]),
              let str = String(data: data, encoding: .utf8) else { return "{}" }
        return str
    }

    func reportText() -> String {
        var lines = ["iPhone Diagnostic Report",
                     "Дата: \(Date().formatted())",
                     "Модель: \(UIDevice.current.modelIdentifier)  iOS \(UIDevice.current.systemVersion)",
                     ""]
        for t in allTests {
            let s = status(t.id)
            let n = note(t.id)
            lines.append("\(s.label.padding(toLength: 7, withPad: " ", startingAt: 0)) \(t.name)\(n.isEmpty ? "" : " — \(n)")")
        }
        lines.append("")
        lines.append("Итог: \(passCount) PASS, \(failCount) FAIL")
        return lines.joined(separator: "\n")
    }
}

extension UIDevice {
    /// Машинное имя модели, напр. "iPhone15,2".
    var modelIdentifier: String {
        var sys = utsname()
        uname(&sys)
        let mirror = Mirror(reflecting: sys.machine)
        return mirror.children.reduce(into: "") { acc, el in
            if let v = el.value as? Int8, v != 0 {
                acc.append(Character(UnicodeScalar(UInt8(v))))
            }
        }
    }
}
