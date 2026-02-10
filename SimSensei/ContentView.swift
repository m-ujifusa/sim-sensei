import SwiftUI

struct ContentView: View {
    @StateObject private var cameraViewModel = CameraViewModel()
    @StateObject private var analysisViewModel = AnalysisViewModel()
    @State private var showSettings = false
    @State private var showHistory = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                switch analysisViewModel.appState {
                case .camera:
                    CameraView(
                        cameraViewModel: cameraViewModel,
                        onCapture: handleCapture
                    )
                case .analyzing:
                    analysisLoadingView
                case .results:
                    AnalysisView(
                        viewModel: analysisViewModel,
                        onNewShot: resetToCamera,
                        onFollowUp: sendFollowUp
                    )
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showHistory = true
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundColor(.white)
                    }
                }
                ToolbarItem(placement: .principal) {
                    Text("Sim Sensei")
                        .font(.headline)
                        .foregroundColor(.white)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundColor(.white)
                    }
                }
            }
            .toolbarBackground(.black, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showHistory) {
                ShotHistoryView()
            }
        }
    }

    private var analysisLoadingView: some View {
        VStack(spacing: 24) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(.green)

            Text("Analyzing your shot...")
                .font(.title3)
                .foregroundColor(.white)

            if analysisViewModel.ocrComplete {
                Text("\(analysisViewModel.currentShotData?.extractedFieldCount ?? 0) data points extracted")
                    .font(.subheadline)
                    .foregroundColor(.green)
            } else {
                Text("Reading simulator screen...")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
        }
    }

    private func handleCapture(_ image: UIImage) {
        analysisViewModel.analyzeShot(from: image)
    }

    private func resetToCamera() {
        analysisViewModel.appState = .camera
    }

    private func sendFollowUp(_ message: String) {
        analysisViewModel.sendFollowUp(message)
    }
}

#Preview {
    ContentView()
}
