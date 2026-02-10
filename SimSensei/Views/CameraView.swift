import SwiftUI

struct CameraView: View {
    @ObservedObject var cameraViewModel: CameraViewModel
    var onCapture: (UIImage) -> Void

    var body: some View {
        ZStack {
            if cameraViewModel.cameraService.permissionGranted {
                CameraPreviewView(session: cameraViewModel.cameraService.session)
                    .ignoresSafeArea()
                    .onAppear {
                        cameraViewModel.startCamera()
                    }
                    .onDisappear {
                        cameraViewModel.stopCamera()
                    }

                cameraOverlay
            } else {
                permissionDeniedView
            }
        }
    }

    private var cameraOverlay: some View {
        VStack {
            Spacer()

            // Guide frame overlay
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.green.opacity(0.6), lineWidth: 2)
                .frame(width: 300, height: 200)
                .overlay {
                    Text("Align simulator screen here")
                        .font(.caption)
                        .foregroundColor(.green.opacity(0.8))
                        .offset(y: -80)
                }

            Spacer()

            // Capture button
            HStack {
                Spacer()

                Button {
                    cameraViewModel.capturePhoto { image in
                        if let image = image {
                            onCapture(image)
                        }
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 72, height: 72)
                        Circle()
                            .stroke(Color.white, lineWidth: 3)
                            .frame(width: 82, height: 82)

                        if cameraViewModel.isCapturing {
                            ProgressView()
                                .tint(.black)
                        } else {
                            Image(systemName: "camera.viewfinder")
                                .font(.title2)
                                .foregroundColor(.black)
                        }
                    }
                }
                .disabled(cameraViewModel.isCapturing)

                Spacer()
            }
            .padding(.bottom, 40)
        }
    }

    private var permissionDeniedView: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.fill")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("Camera Access Required")
                .font(.title2)
                .foregroundColor(.white)

            Text("Sim Sensei needs camera access to capture your simulator screen. Please enable it in Settings.")
                .font(.body)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
        }
    }
}
