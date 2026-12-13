import AVFoundation
import SwiftUI
import UIKit

/// SHP-06, search by photo: the camera, and a button that "finds" similar items.
///
/// A demo: no picture is taken, and the result is always the same search. For a recorder the
/// camera preview is content with no structure, which must become a placeholder
/// (catalog row PLC-05), and the screen asks for a permission in a system dialog.
struct PhotoSearchScreen: View {
    @Environment(ShopState.self) private var shop
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private enum Access {
        case unknown, granted, denied
    }

    @State private var access: Access
    @State private var feed = CameraFeed()
    /// False when the device has no camera the app can use, as in the simulator.
    @State private var hasCamera = true
    @State private var searching = false

    init() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: _access = State(initialValue: .granted)
        case .denied, .restricted: _access = State(initialValue: .denied)
        default: _access = State(initialValue: .unknown)
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if access == .granted {
                camera
            } else {
                permission
            }
            if searching {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()
                    .overlay {
                        VStack(spacing: 16) {
                            ProgressView()
                                .controlSize(.large)
                            Text("Looking for similar items…")
                                .appFont(.bodyLarge)
                        }
                        .padding(24)
                        .foregroundStyle(Theme.onSurface)
                        .background(Theme.surfaceContainerHigh, in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
                    }
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .topLeading) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
            }
            .padding(.leading, 8)
            .accessibilityLabel("Close the camera")
            .accessibilityIdentifier("SHP-06-photo-close")
        }
        .animation(.easeInOut(duration: 0.2), value: searching)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .task(id: access) {
            guard access == .granted else { return }
            hasCamera = feed.configure()
            if hasCamera {
                feed.start()
            }
        }
        .onDisappear { feed.stop() }
        .accessibilityIdentifier("SHP-06-photo-screen")
        .screenName("shop/photo-search")
    }

    // MARK: Before the permission

    private var permission: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera")
                .font(.system(size: 52))
                .accessibilityHidden(true)
            Text(access == .denied ? "Camera access is off" : "Search with your camera")
                .appFont(.headlineSmall)
            Text(
                access == .denied
                    ? "Turn on camera access for this app in Settings to search by photo."
                    : "Point your camera at something you like and the shop finds similar items. No picture is taken or saved."
            )
            .appFont(.bodyLarge)
            .opacity(0.8)
            if access == .denied {
                // iOS asks once only; after a no, the way back is the Settings app.
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(CameraButtonStyle())
                .accessibilityIdentifier("SHP-06-camera-settings")
            } else {
                Button("Allow camera") {
                    Task {
                        access = await AVCaptureDevice.requestAccess(for: .video) ? .granted : .denied
                    }
                }
                .buttonStyle(CameraButtonStyle())
                .accessibilityIdentifier("SHP-06-camera-allow")
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .padding(32)
        .accessibilityIdentifier("SHP-06-camera-permission")
    }

    // MARK: The camera

    private var camera: some View {
        ZStack {
            if hasCamera {
                CameraPreview(session: feed.session)
                    .ignoresSafeArea()
                    .accessibilityLabel("Camera")
                    .accessibilityIdentifier("SHP-06-viewfinder")
            } else {
                VStack(spacing: 8) {
                    Text("No camera")
                        .appFont(.headlineSmall)
                    Text("This device has no camera the app can use. The demo search still works: tap the button below.")
                        .appFont(.bodyLarge)
                        .opacity(0.8)
                }
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding(32)
                .accessibilityIdentifier("SHP-06-no-camera")
            }
            if hasCamera {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(.white.opacity(0.85), lineWidth: 3)
                    .frame(width: 260, height: 260)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            if hasCamera {
                Text("Point at a dress, a bag or a pair of glasses")
                    .appFont(.titleMedium)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.top, 72)
            }
        }
        .overlay(alignment: .bottom) {
            Button(action: search) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(width: 76, height: 76)
                    .background(.white, in: Circle())
                    .padding(4)
                    .overlay { Circle().strokeBorder(.white.opacity(0.5), lineWidth: 4) }
            }
            .buttonStyle(PressScaleButtonStyle())
            .disabled(searching)
            .padding(.bottom, 40)
            .accessibilityLabel("Find similar items")
            .accessibilityIdentifier("SHP-06-shutter")
        }
    }

    /// The fake search: a short wait, then always the same result.
    private func search() {
        searching = true
        Task {
            try? await Task.sleep(for: .milliseconds(1500))
            shop.photoSearchQuery = "dress"
            dismiss()
        }
    }
}

private struct CameraButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .appFont(.labelLarge)
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(.black)
            .background(.white, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .padding(.top, 8)
    }
}

/// The capture session: a preview only, from the back camera or else the front one.
/// The session is started and stopped off the main thread, as AVFoundation asks.
private nonisolated final class CameraFeed: @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "com.example.rrmobile.swiftui.camera")
    private var configured = false

    /// Adds the camera. Returns false when the device has none.
    func configure() -> Bool {
        if configured { return true }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else { return false }
        session.addInput(input)
        configured = true
        return true
    }

    func start() {
        queue.async {
            if !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }
}

/// The camera's picture, in a UIKit view whose layer is the preview layer.
private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var previewLayer: AVCaptureVideoPreviewLayer {
            // The layer class above makes this cast always succeed.
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}
