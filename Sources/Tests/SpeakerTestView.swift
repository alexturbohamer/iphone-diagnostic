import SwiftUI
import AVFoundation

/// Генератор синусоидальных тонов через AVAudioEngine с управлением панорамой.
final class TonePlayer: ObservableObject {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private var phase: Double = 0
    private var frequency: Double = 440
    private let sampleRate: Double = 44100

    func play(frequency: Double, pan: Float) {
        stop()
        self.frequency = frequency
        let twoPi = 2 * Double.pi

        let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let increment = twoPi * self.frequency / self.sampleRate
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            for frame in 0..<Int(frameCount) {
                let value = Float(sin(self.phase)) * 0.4
                self.phase += increment
                if self.phase > twoPi { self.phase -= twoPi }
                for buffer in abl {
                    let ptr = buffer.mData!.assumingMemoryBound(to: Float.self)
                    ptr[frame] = value
                }
            }
            return noErr
        }

        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: nil)
        engine.mainMixerNode.pan = pan
        sourceNode = node

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback)
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
        } catch {
            print("Engine error: \(error)")
        }
    }

    func stop() {
        if let node = sourceNode {
            engine.detach(node)
            sourceNode = nil
        }
        if engine.isRunning { engine.stop() }
        phase = 0
    }
}

struct SpeakerTestView: View {
    let onDone: (TestStatus, String) -> Void
    @StateObject private var player = TonePlayer()

    private struct Tone: Identifiable {
        let id = UUID()
        let label: String
        let hz: Double
        let pan: Float
    }
    private let tones: [Tone] = [
        .init(label: "Низкие 200 Гц", hz: 200, pan: 0),
        .init(label: "Средние 1000 Гц", hz: 1000, pan: 0),
        .init(label: "Высокие 8000 Гц", hz: 8000, pan: 0),
        .init(label: "Левый канал", hz: 440, pan: -1),
        .init(label: "Правый канал", hz: 440, pan: 1),
    ]
    @State private var heard: [String: Bool] = [:]
    @State private var playing: UUID?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                TestTopBar(title: "Динамик") { player.stop(); onDone(.skip, "Пропущен") }

                ScrollView {
                    VStack(spacing: 12) {
                        Text("Громкость на максимум")
                            .font(.footnote).foregroundColor(.secondary)
                            .padding(.top, 8)

                        ForEach(tones) { tone in
                            toneRow(tone)
                        }
                    }
                    .padding(16)
                }

                PassFailBar(onPass: { player.stop(); onDone(.pass, summary) },
                            onFail: { player.stop(); onDone(.fail, summary) })
                    .padding(.bottom, 12)
            }
        }
        .onDisappear { player.stop() }
    }

    private func toneRow(_ tone: Tone) -> some View {
        VStack(spacing: 10) {
            Text(tone.label).font(.headline).foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                Button {
                    player.play(frequency: tone.hz, pan: tone.pan)
                    playing = tone.id
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                        if playing == tone.id { player.stop(); playing = nil }
                    }
                } label: {
                    Label("Играть", systemImage: "play.fill").font(.subheadline)
                }
                .buttonStyle(.borderedProminent).tint(.blue)

                Button { heard[tone.label] = true } label: {
                    Image(systemName: "checkmark").font(.subheadline)
                }
                .buttonStyle(.borderedProminent)
                .tint(heard[tone.label] == true ? .green : .gray)

                Button { heard[tone.label] = false } label: {
                    Image(systemName: "xmark").font(.subheadline)
                }
                .buttonStyle(.borderedProminent)
                .tint(heard[tone.label] == false ? .red : .gray)

                Spacer()
            }
        }
        .padding(14)
        .background(Color(white: 0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var summary: String {
        tones.map { "\($0.label): \(heard[$0.label] == true ? "✓" : heard[$0.label] == false ? "✗" : "?")" }
            .joined(separator: ", ")
    }
}
