import SwiftUI

enum AppState {
    case camera
    case analyzing
    case results
}

@MainActor
class AnalysisViewModel: ObservableObject {
    @Published var appState: AppState = .camera
    @Published var messages: [AnalysisMessage] = []
    @Published var currentShotData: ShotData?
    @Published var ocrComplete = false
    @Published var errorMessage: String?
    @Published var isLoadingFollowUp = false

    private let ocrService = OCRService()
    private let apiService = ClaudeAPIService()

    func analyzeShot(from image: UIImage) {
        appState = .analyzing
        ocrComplete = false
        messages = []
        errorMessage = nil
        apiService.resetConversation()

        Task {
            do {
                // Step 1: OCR extraction
                let ocrResult = try await ocrService.extractShotData(from: image)
                currentShotData = ocrResult.shotData
                ocrComplete = true

                if ocrResult.shotData.extractedFieldCount == 0 {
                    throw OCRError.noDataFound
                }

                // Add system message showing extracted data
                let dataMessage = AnalysisMessage(
                    role: .system,
                    content: "Extracted \(ocrResult.shotData.extractedFieldCount) data points (confidence: \(String(format: "%.0f%%", ocrResult.confidence * 100)))"
                )
                messages.append(dataMessage)

                // Step 2: Send to Claude for analysis
                let analysis = try await apiService.analyzeShot(ocrResult.shotData)

                let assistantMessage = AnalysisMessage(
                    role: .assistant,
                    content: analysis
                )
                messages.append(assistantMessage)

                // Save to history
                let session = ShotSession(
                    shotData: ocrResult.shotData,
                    analysisText: analysis
                )
                ShotHistoryManager.shared.addSession(session)

                appState = .results

            } catch {
                errorMessage = error.localizedDescription
                let errorMsg = AnalysisMessage(
                    role: .system,
                    content: "Error: \(error.localizedDescription)"
                )
                messages.append(errorMsg)
                appState = .results
            }
        }
    }

    func sendFollowUp(_ message: String) {
        let userMessage = AnalysisMessage(role: .user, content: message)
        messages.append(userMessage)
        isLoadingFollowUp = true

        Task {
            do {
                let response = try await apiService.sendFollowUp(message)
                let assistantMessage = AnalysisMessage(
                    role: .assistant,
                    content: response
                )
                messages.append(assistantMessage)
            } catch {
                let errorMsg = AnalysisMessage(
                    role: .system,
                    content: "Error: \(error.localizedDescription)"
                )
                messages.append(errorMsg)
            }
            isLoadingFollowUp = false
        }
    }
}
