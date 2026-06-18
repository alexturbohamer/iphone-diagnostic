import SwiftUI

struct ContentView: View {
    @EnvironmentObject var state: DiagnosticState
    @State private var active: TestDef?
    @State private var showReport = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    progressHeader
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 8, trailing: 0))
                }

                Section {
                    ForEach(allTests) { t in
                        Button { active = t } label: { row(t) }
                    }
                }

                Section {
                    Button {
                        showReport = true
                    } label: {
                        HStack {
                            Spacer()
                            Text("Итоговый отчёт").bold()
                            Image(systemName: "arrow.right")
                            Spacer()
                        }
                        .foregroundColor(.white)
                        .padding(.vertical, 6)
                    }
                    .listRowBackground(Color.blue)
                }
            }
            .navigationTitle("Диагностика")
            .fullScreenCover(item: $active) { t in
                testView(for: t)
            }
            .fullScreenCover(isPresented: $showReport) {
                ReportView()
            }
        }
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressView(value: Double(state.doneCount), total: Double(allTests.count))
                .tint(.blue)
            Text("\(state.doneCount) из \(allTests.count) пройдено · \(state.passCount) PASS, \(state.failCount) FAIL")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
    }

    private func row(_ t: TestDef) -> some View {
        let s = state.status(t.id)
        return HStack(spacing: 14) {
            Image(systemName: t.icon)
                .font(.title2)
                .frame(width: 32)
                .foregroundColor(.white)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.name).font(.headline).foregroundColor(.white)
                Text(t.desc).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            Text(s.label)
                .font(.caption.bold())
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(s.color.opacity(0.2))
                .foregroundColor(s.color)
                .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func testView(for t: TestDef) -> some View {
        let done: (TestStatus, String) -> Void = { status, note in
            state.set(t.id, status, note: note)
            active = nil
        }
        switch t.id {
        case "touch":   TouchTestView(onDone: done)
        case "display": DisplayTestView(onDone: done)
        case "speaker": SpeakerTestView(onDone: done)
        case "mic":     MicrophoneTestView(onDone: done)
        case "camera":  CameraTestView(onDone: done)
        case "sensors": SensorsTestView(onDone: done)
        case "manual":  ManualTestView(onDone: done)
        default:        EmptyView()
        }
    }
}
