import SwiftUI
import AVFoundation

class CameraViewModel: ObservableObject {
    @Published var cameraService = CameraService()
    @Published var showPermissionAlert = false
    @Published var capturedImage: UIImage?
    @Published var isCapturing = false

    func startCamera() {
        if cameraService.permissionGranted {
            cameraService.startSession()
        } else {
            showPermissionAlert = true
        }
    }

    func stopCamera() {
        cameraService.stopSession()
    }

    func capturePhoto(completion: @escaping (UIImage?) -> Void) {
        guard !isCapturing else { return }
        isCapturing = true

        cameraService.capturePhoto { [weak self] image in
            DispatchQueue.main.async {
                self?.isCapturing = false
                self?.capturedImage = image
                completion(image)
            }
        }
    }
}
