import SwiftUI
import AVFoundation

/// Перечисляет все физические камеры устройства и даёт превью + снимок каждой.
final class CameraTester: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    @Published var devices: [AVCaptureDevice] = []
    @Published var capturedImage: UIImage?
    @Published var error: String?

    private let photoOutput = AVCapturePhotoOutput()
    private let queue = DispatchQueue(label: "camera.session")

    func discover() {
        let types: [AVCaptureDevice.DeviceType] = [
            .builtInWideAngleCamera,
            .builtInUltraWideCamera,
            .builtInTelephotoCamera,
            .builtInTrueDepthCamera
        ]
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: types, mediaType: .video, position: .unspecified)
        // Уникализируем по uniqueID, сортируем: фронталки в конец
        var seen = Set<String>()
        devices = discovery.devices.filter { seen.insert($0.uniqueID).inserted }
            .sorted { a, b in
                if a.position != b.position { return a.position.rawValue < b.position.rawValue }
                return a.localizedName < b.localizedName
            }
    }

    /// Русское имя камеры.
    func displayName(_ d: AVCaptureDevice) -> String {
        let pos = d.position == .front ? "Фронтальная" : "Основная"
        let kind: String
        switch d.deviceType {
        case .builtInUltraWideCamera: kind = "ультраширокая 0.5×"
        case .builtInTelephotoCamera: kind = "телефото"
        case .builtInTrueDepthCamera: kind = "TrueDepth"
        case .builtInWideAngleCamera: kind = "основная 1×"
        default:                      kind = d.localizedName
        }
        return "\(pos): \(kind)"
    }

    func start(device: AVCaptureDevice) {
        capturedImage = nil
        queue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.inputs.forEach { self.session.removeInput($0) }
            if !self.session.outputs.contains(self.photoOutput),
               self.session.canAddOutput(self.photoOutput) {
                self.session.addOutput(self.photoOutput)
            }
            do {
                let input = try AVCaptureDeviceInput(device: device)
                if self.session.canAddInput(input) { self.session.addInput(input) }
            } catch {
                DispatchQueue.main.async { self.error = error.localizedDescription }
            }
            self.session.commitConfiguration()
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    func capture() {
        queue.async { [weak self] in
            guard let self else { return }
            self.photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }
    }

    func clearPhoto() { capturedImage = nil }

    func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let data = photo.fileDataRepresentation(), let img = UIImage(data: data) {
            DispatchQueue.main.async { self.capturedImage = img }
        }
    }
}

/// UIView с AVCaptureVideoPreviewLayer.
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let v = PreviewUIView()
        v.videoPreviewLayer.session = session
        v.videoPreviewLayer.videoGravity = .resizeAspectFill
        return v
    }
    func updateUIView(_ uiView: PreviewUIView, context: Context) {}

    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

struct CameraTestView: View {
    let onDone: (TestStatus, String) -> Void
    @StateObject private var cam = CameraTester()
    @State private var idx = 0
    @State private var statuses: [TestStatus] = []

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if cam.devices.isEmpty {
                ProgressView("Поиск камер…").tint(.white).foregroundColor(.white)
            } else {
                // Превью или снимок
                if let img = cam.capturedImage {
                    Image(uiImage: img).resizable().scaledToFit().ignoresSafeArea()
                } else {
                    CameraPreview(session: cam.session).ignoresSafeArea()
                }

                VStack {
                    TestTopBar(title: cameraTitle) { cam.stop(); onDone(.skip, "Пропущен") }
                    Spacer()
                    StepDots(total: cam.devices.count, current: idx, statuses: statuses)
                        .padding(.bottom, 8)
                    controls
                    PassFailBar(onPass: { rate(.pass) }, onFail: { rate(.fail) })
                        .padding(.bottom, 12)
                }
            }
        }
        .onAppear {
            cam.discover()
            statuses = Array(repeating: .pending, count: max(cam.devices.count, 1))
            if let first = cam.devices.first { cam.start(device: first) }
        }
        .onDisappear { cam.stop() }
    }

    private var cameraTitle: String {
        guard idx < cam.devices.count else { return "Камера" }
        return "\(idx + 1)/\(cam.devices.count) · \(cam.displayName(cam.devices[idx]))"
    }

    private var controls: some View {
        HStack(spacing: 12) {
            if cam.capturedImage == nil {
                Button { cam.capture() } label: {
                    Label("Снимок", systemImage: "camera").frame(maxWidth: .infinity)
                }.buttonStyle(BigButton(color: .gray))
            } else {
                Button { cam.clearPhoto() } label: {
                    Label("Превью", systemImage: "video").frame(maxWidth: .infinity)
                }.buttonStyle(BigButton(color: .gray))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func rate(_ status: TestStatus) {
        if idx < statuses.count { statuses[idx] = status }
        cam.clearPhoto()
        if idx < cam.devices.count - 1 {
            idx += 1
            cam.start(device: cam.devices[idx])
        } else {
            finish()
        }
    }

    private func finish() {
        let summary = zip(cam.devices, statuses)
            .map { "\(cam.displayName($0)): \($1 == .pass ? "✓" : "✗")" }
            .joined(separator: ", ")
        let anyFail = statuses.contains(.fail)
        cam.stop()
        onDone(anyFail ? .fail : .pass, summary)
    }
}
