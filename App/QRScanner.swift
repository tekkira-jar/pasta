import SwiftUI
import AVFoundation

// Сканер QR-кода камерой (AVCaptureSession + AVFoundation).
// При отказе в разрешении показывает кнопку перехода в настройки iOS.
struct QRScannerView: View {
    var onResult: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var auth = AVCaptureDevice.authorizationStatus(for: .video)

    var body: some View {
        Group {
            switch auth {
            case .authorized:
                QRPreview(onResult: { text in
                    onResult(text)
                    dismiss()
                })
            case .notDetermined:
                // Запрос разрешения выполнится при открытии превью
                // во вложенном экране ниже через кнопку.
                VStack(spacing: 16) {
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 44, weight: .light))
                    Text("Нужен доступ к камере, чтобы сканировать QR-код подписки.")
                        .multilineTextAlignment(.center).foregroundStyle(.secondary)
                    Button("Разрешить доступ к камере") {
                        AVCaptureDevice.requestAccess(for: .video) { _ in
                            DispatchQueue.main.async {
                                auth = AVCaptureDevice.authorizationStatus(for: .video)
                            }
                        }
                    }.buttonStyle(.borderedProminent)
                    QRPreview(onResult: { text in
                        onResult(text)
                        dismiss()
                    }).frame(height: 1).opacity(0.01)
                }
                .padding()
            default:
                VStack(spacing: 16) {
                    Image(systemName: "camera.slash")
                        .font(.system(size: 44, weight: .light))
                    Text("Доступ к камере запрещён. Разрешите его в настройках iOS.")
                        .multilineTextAlignment(.center).foregroundStyle(.secondary)
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        Link("Открыть настройки", destination: url)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Сканировать QR")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct QRPreview: UIViewControllerRepresentable {
    var onResult: (String) -> Void

    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        vc.view.backgroundColor = .black
        let session = AVCaptureSession()
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return vc }
        session.addInput(input)
        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else { return vc }
        session.addOutput(output)
        output.setMetadataObjectsDelegate(context.coordinator, queue: .main)
        output.metadataObjectTypes = [.qr]
        let preview = AVCaptureVideoPreviewLayer(session: session)
        preview.videoGravity = .resizeAspectFill
        preview.frame = UIScreen.main.bounds
        vc.view.layer.addSublayer(preview)
        context.coordinator.session = session
        DispatchQueue.global(qos: .userInitiated).async { session.startRunning() }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onResult: onResult) }

    final class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {
        var session: AVCaptureSession?
        let onResult: (String) -> Void
        private var delivered = false
        init(onResult: @escaping (String) -> Void) { self.onResult = onResult }
        func metadataOutput(_ output: AVCaptureMetadataOutput,
                            didOutput metadataObjects: [AVMetadataObject],
                            from connection: AVCaptureConnection) {
            guard !delivered,
                  let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
                  let text = object.stringValue, !text.isEmpty else { return }
            delivered = true
            session?.stopRunning()
            onResult(text)
        }
    }
}
