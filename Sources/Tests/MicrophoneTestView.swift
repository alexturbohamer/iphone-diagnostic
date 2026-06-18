import SwiftUI
import AVFoundation

/// Обёртка над AVAudioSession: перечисляет физические источники встроенного
/// микрофона (Bottom / Front / Back) и позволяет записывать с каждого отдельно.
final class MicTester: NSObject, ObservableObject {
    @Published var sources: [AVAudioSessionDataSourceDescription] = []
    @Published var level: Float = 0          // 0…1
    @Published var isRecording = false
    @Published var hasRecording = false
    @Published var setupError: String?

    private let session = AVAudioSession.sharedInstance()
    private var builtInMic: AVAudioSessionPortDescription?
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var meterTimer: Timer?

    private var fileURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("mic_test.m4a")
    }

    func setup() {
        do {
            try session.setCategory(.playAndRecord, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
            guard let input = session.availableInputs?.first(where: { $0.portType == .builtInMic }) else {
                setupError = "Встроенный микрофон не найден"
                return
            }
            builtInMic = input
            sources = input.dataSources ?? []
        } catch {
            setupError = error.localizedDescription
        }
    }

    /// Человекочитаемое имя источника на русском.
    func displayName(_ ds: AVAudioSessionDataSourceDescription) -> String {
        switch ds.dataSourceName.lowercased() {
        case "bottom": return "Нижний микрофон"
        case "front":  return "Верхний (фронтальный) микрофон"
        case "back":   return "Задний микрофон"
        case "top":    return "Верхний микрофон"
        default:       return ds.dataSourceName
        }
    }

    func select(_ ds: AVAudioSessionDataSourceDescription) {
        guard let mic = builtInMic else { return }
        do {
            try mic.setPreferredDataSource(ds)
            try session.setPreferredInput(mic)
        } catch {
            setupError = error.localizedDescription
        }
    }

    func record(seconds: Double = 3) {
        stopPlayback()
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        do {
            recorder = try AVAudioRecorder(url: fileURL, settings: settings)
            recorder?.isMeteringEnabled = true
            recorder?.record(forDuration: seconds)
            isRecording = true
            hasRecording = false
            startMetering()
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds + 0.1) { [weak self] in
                self?.finishRecording()
            }
        } catch {
            setupError = error.localizedDescription
        }
    }

    private func startMetering() {
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self, let r = self.recorder, r.isRecording else { return }
            r.updateMeters()
            let db = r.averagePower(forChannel: 0)        // -160…0
            let normalized = max(0, (db + 50) / 50)        // -50 dB → 0, 0 dB → 1
            DispatchQueue.main.async { self.level = min(1, normalized) }
        }
    }

    private func finishRecording() {
        recorder?.stop()
        meterTimer?.invalidate()
        meterTimer = nil
        isRecording = false
        level = 0
        hasRecording = FileManager.default.fileExists(atPath: fileURL.path)
    }

    func play() {
        do {
            player = try AVAudioPlayer(contentsOf: fileURL)
            player?.play()
        } catch {
            setupError = error.localizedDescription
        }
    }

    private func stopPlayback() {
        player?.stop()
        player = nil
    }

    func teardown() {
        recorder?.stop()
        meterTimer?.invalidate()
        stopPlayback()
        try? session.setActive(false)
    }
}

struct MicrophoneTestView: View {
    let onDone: (TestStatus, String) -> Void
    @StateObject private var mic = MicTester()
    @State private var idx = 0
    @State private var statuses: [TestStatus] = []

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                TestTopBar(title: "Микрофоны") { mic.teardown(); onDone(.skip, "Пропущен") }

                if let err = mic.setupError {
                    errorView(err)
                } else if mic.sources.isEmpty {
                    ProgressView("Поиск микрофонов…").tint(.white).foregroundColor(.white)
                        .frame(maxHeight: .infinity)
                } else {
                    content
                }
            }
        }
        .onAppear {
            mic.setup()
            statuses = Array(repeating: .pending, count: max(mic.sources.count, 1))
            if let first = mic.sources.first { mic.select(first) }
        }
        .onDisappear { mic.teardown() }
    }

    @ViewBuilder
    private var content: some View {
        let ds = mic.sources[idx]
        VStack(spacing: 18) {
            Text("МИКРОФОН \(idx + 1) ИЗ \(mic.sources.count)")
                .font(.caption.bold()).foregroundColor(.blue)

            Text(mic.displayName(ds))
                .font(.title2.bold()).foregroundColor(.white)
                .multilineTextAlignment(.center)

            Text("Зажми пальцем два других микрофона, говори у этого, затем прослушай.")
                .font(.footnote).foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            // Volume meter
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule().fill(Color.green)
                        .frame(width: geo.size.width * CGFloat(mic.level))
                }
            }
            .frame(height: 36)
            .padding(.horizontal, 32)

            Button {
                mic.record()
            } label: {
                Label(mic.isRecording ? "Запись…" : "Записать (3 сек)",
                      systemImage: mic.isRecording ? "waveform" : "record.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(BigButton(color: .blue))
            .disabled(mic.isRecording)
            .padding(.horizontal, 32)

            if mic.hasRecording {
                Button {
                    mic.play()
                } label: {
                    Label("Прослушать", systemImage: "play.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BigButton(color: .gray))
                .padding(.horizontal, 32)
            }

            Spacer()

            StepDots(total: mic.sources.count, current: idx, statuses: statuses)

            PassFailBar(passTitle: "Слышно чётко", failTitle: "Тихо / шум",
                        onPass: { rate(.pass) }, onFail: { rate(.fail) })
                .padding(.bottom, 12)
        }
        .padding(.top, 12)
    }

    private func errorView(_ msg: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "mic.slash").font(.system(size: 50)).foregroundColor(.red)
            Text("Ошибка доступа к микрофону").font(.headline).foregroundColor(.white)
            Text(msg).font(.footnote).foregroundColor(.secondary)
                .multilineTextAlignment(.center).padding(.horizontal, 30)
            Button("Закрыть") { mic.teardown(); onDone(.skip, msg) }
                .buttonStyle(BigButton(color: .gray)).padding(.horizontal, 60)
        }
        .frame(maxHeight: .infinity)
    }

    private func rate(_ status: TestStatus) {
        if idx < statuses.count { statuses[idx] = status }
        if idx < mic.sources.count - 1 {
            idx += 1
            mic.hasRecording = false
            mic.select(mic.sources[idx])
        } else {
            finish()
        }
    }

    private func finish() {
        let summary = zip(mic.sources, statuses)
            .map { "\(mic.displayName($0).replacingOccurrences(of: " микрофон", with: "")): \($1 == .pass ? "✓" : "✗")" }
            .joined(separator: ", ")
        let anyFail = statuses.contains(.fail)
        mic.teardown()
        onDone(anyFail ? .fail : .pass, summary)
    }
}
