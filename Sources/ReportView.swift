import SwiftUI
import UIKit

struct ReportView: View {
    @EnvironmentObject var state: DiagnosticState
    @Environment(\.dismiss) private var dismiss
    @State private var showShare = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 6) {
                        Text("\(state.passCount) / \(allTests.count)")
                            .font(.system(size: 44, weight: .black))
                            .foregroundColor(state.failCount == 0 ? .green
                                             : state.passCount > state.failCount ? .orange : .red)
                        Text(Date().formatted())
                            .font(.caption).foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }

                Section {
                    ForEach(allTests) { t in
                        let s = state.status(t.id)
                        HStack {
                            Image(systemName: icon(for: s))
                                .foregroundColor(s.color)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(t.name).font(.body)
                                if !state.note(t.id).isEmpty {
                                    Text(state.note(t.id))
                                        .font(.caption2).foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                            Text(s.label).font(.caption.bold()).foregroundColor(s.color)
                        }
                    }
                }

                Section("JSON") {
                    Text(state.reportJSON())
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Отчёт")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showShare = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .sheet(isPresented: $showShare) {
                ShareSheet(items: [state.reportText(),
                                   ReportFile.make(json: state.reportJSON())])
            }
        }
    }

    private func icon(for s: TestStatus) -> String {
        switch s {
        case .pass:    return "checkmark.circle.fill"
        case .fail:    return "xmark.circle.fill"
        case .skip:    return "minus.circle.fill"
        case .pending: return "circle"
        }
    }
}

/// Сохраняет JSON во временный .json для шаринга как файла.
enum ReportFile {
    static func make(json: String) -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("diagnostic-\(Int(Date().timeIntervalSince1970)).json")
        try? json.data(using: .utf8)?.write(to: url)
        return url
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
