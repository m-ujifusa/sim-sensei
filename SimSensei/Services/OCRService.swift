import Vision
import UIKit

class OCRService {

    struct OCRResult {
        let shotData: ShotData
        let rawText: [String]
        let confidence: Double
    }

    func extractShotData(from image: UIImage) async throws -> OCRResult {
        guard let cgImage = image.cgImage else {
            throw OCRError.invalidImage
        }

        let recognizedText = try await performOCR(on: cgImage)

        let shotData = parseRecognizedText(recognizedText)
        let avgConfidence = recognizedText.reduce(0.0) { $0 + $1.confidence }
            / max(Double(recognizedText.count), 1.0)

        return OCRResult(
            shotData: shotData,
            rawText: recognizedText.map { $0.text },
            confidence: avgConfidence
        )
    }

    private func performOCR(on image: CGImage) async throws -> [(text: String, confidence: Float)] {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                let results: [(text: String, confidence: Float)] = observations.compactMap { observation in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    return (text: candidate.string, confidence: candidate.confidence)
                }

                continuation.resume(returning: results)
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    private func parseRecognizedText(_ entries: [(text: String, confidence: Float)]) -> ShotData {
        let texts = entries.map { $0.text }
        let joinedText = texts.joined(separator: " | ")

        var ballData = BallData()
        var clubData = ClubData()
        var clubType: String?

        // Try to extract club type
        clubType = extractClubType(from: texts)

        // Parse each recognized text line for known metrics
        for text in texts {
            let normalized = text.lowercased().trimmingCharacters(in: .whitespaces)

            // Launch Angle
            if let value = extractValue(from: texts, labels: ["launch angle", "launch", "la"]) {
                ballData.launchAngleDeg = value
            }

            // Ball Speed
            if let value = extractValue(from: texts, labels: ["ball speed", "ball spd"]) {
                ballData.speedMph = value
            }

            // Back Spin
            if let value = extractValue(from: texts, labels: ["back spin", "backspin"]) {
                ballData.backspinRpm = Int(value)
            }

            // Side Spin
            if let value = extractValue(from: texts, labels: ["side spin", "sidespin"]) {
                ballData.sidespinRpm = Int(value)
                ballData.sidespinDirection = extractDirection(from: texts, labels: ["side spin", "sidespin"])
            }

            // Side Angle
            if let value = extractValue(from: texts, labels: ["side angle"]) {
                ballData.sideAngleDeg = value
                ballData.sideAngleDirection = extractDirection(from: texts, labels: ["side angle"])
            }

            // Carry
            if let value = extractValue(from: texts, labels: ["carry"]) {
                ballData.carryYards = value
            }

            // Total
            if let value = extractValue(from: texts, labels: ["total"]) {
                ballData.totalYards = value
            }

            // Club Speed
            if let value = extractValue(from: texts, labels: ["club speed", "club spd"]) {
                clubData.speedMph = value
            }

            // Club Path
            if let value = extractValue(from: texts, labels: ["club path", "path"]) {
                clubData.pathDeg = value
                clubData.pathDirection = extractDirection(from: texts, labels: ["club path", "path"])
            }

            // Face Angle
            if let value = extractValue(from: texts, labels: ["face angle", "face"]) {
                clubData.faceAngleDeg = value
                clubData.faceAngleDirection = extractDirection(from: texts, labels: ["face angle", "face"])
            }

            // Attack Angle
            if let value = extractValue(from: texts, labels: ["attack angle", "attack", "aoa"]) {
                clubData.attackAngleDeg = value
            }

            // Smash Factor
            if let value = extractValue(from: texts, labels: ["smash factor", "smash"]) {
                clubData.smashFactor = value
            }
        }

        // Also try to parse numbers directly from the joined text using patterns
        parseNumberPatterns(from: joinedText, ballData: &ballData, clubData: &clubData)

        let avgConfidence = entries.reduce(0.0) { $0 + Double($1.confidence) }
            / max(Double(entries.count), 1.0)

        return ShotData(
            clubType: clubType,
            ballData: ballData,
            clubData: clubData,
            ocrConfidence: avgConfidence
        )
    }

    private func extractClubType(from texts: [String]) -> String? {
        let clubKeywords = [
            "driver", "wood", "iron", "wedge", "putter", "hybrid",
            "1w", "3w", "5w", "7w",
            "1i", "2i", "3i", "4i", "5i", "6i", "7i", "8i", "9i",
            "pw", "sw", "lw", "gw", "aw",
            "pitching", "sand", "lob", "gap"
        ]

        for text in texts {
            let lower = text.lowercased()
            for keyword in clubKeywords {
                if lower.contains(keyword) {
                    return text.trimmingCharacters(in: .whitespaces)
                }
            }
            // Uneekor format: "Wood 3 | Medium | Right | Fairway"
            if lower.contains("wood") || lower.contains("fairway") || lower.contains("tee") {
                return text.trimmingCharacters(in: .whitespaces)
            }
        }

        return nil
    }

    private func extractValue(from texts: [String], labels: [String]) -> Double? {
        for text in texts {
            let lower = text.lowercased()
            for label in labels {
                if lower.contains(label) {
                    // Extract number from this text
                    let numbers = extractNumbers(from: text)
                    if let first = numbers.first {
                        return first
                    }
                }
            }
        }
        return nil
    }

    private func extractDirection(from texts: [String], labels: [String]) -> SideDirection? {
        for text in texts {
            let lower = text.lowercased()
            for label in labels {
                if lower.contains(label) {
                    if lower.contains(" r ") || lower.hasPrefix("r ") || lower.hasSuffix(" r")
                        || text.contains("R ") || text.contains(" R") {
                        return .right
                    }
                    if lower.contains(" l ") || lower.hasPrefix("l ") || lower.hasSuffix(" l")
                        || text.contains("L ") || text.contains(" L") {
                        return .left
                    }
                }
            }
        }
        return nil
    }

    private func extractNumbers(from text: String) -> [Double] {
        let pattern = #"-?\d+\.?\d*"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        let matches = regex.matches(in: text, range: range)

        return matches.compactMap { match in
            guard let range = Range(match.range, in: text) else { return nil }
            return Double(text[range])
        }
    }

    private func parseNumberPatterns(
        from text: String,
        ballData: inout BallData,
        clubData: inout ClubData
    ) {
        // Pattern-based extraction for Uneekor-style layouts
        // These patterns look for label-value pairs with various separators

        let patterns: [(label: String, keyPath: WritableKeyPath<BallData, Double?>)] = [
            ("launch\\s*angle[:\\s]*([\\d.]+)", \BallData.launchAngleDeg),
            ("ball\\s*speed[:\\s]*([\\d.]+)", \BallData.speedMph),
            ("carry[:\\s]*([\\d.]+)", \BallData.carryYards),
            ("total[:\\s]*([\\d.]+)", \BallData.totalYards),
        ]

        let clubPatterns: [(label: String, keyPath: WritableKeyPath<ClubData, Double?>)] = [
            ("club\\s*speed[:\\s]*([\\d.]+)", \ClubData.speedMph),
            ("smash\\s*factor[:\\s]*([\\d.]+)", \ClubData.smashFactor),
        ]

        let intPatterns: [(label: String, keyPath: WritableKeyPath<BallData, Int?>)] = [
            ("back\\s*spin[:\\s]*([\\d]+)", \BallData.backspinRpm),
            ("side\\s*spin[:\\s]*([\\d]+)", \BallData.sidespinRpm),
        ]

        let lower = text.lowercased()

        for (pattern, keyPath) in patterns {
            if ballData[keyPath: keyPath] == nil {
                if let match = lower.range(of: pattern, options: .regularExpression) {
                    let matchText = String(lower[match])
                    let numbers = extractNumbers(from: matchText)
                    if let value = numbers.last {
                        ballData[keyPath: keyPath] = value
                    }
                }
            }
        }

        for (pattern, keyPath) in clubPatterns {
            if clubData[keyPath: keyPath] == nil {
                if let match = lower.range(of: pattern, options: .regularExpression) {
                    let matchText = String(lower[match])
                    let numbers = extractNumbers(from: matchText)
                    if let value = numbers.last {
                        clubData[keyPath: keyPath] = value
                    }
                }
            }
        }

        for (pattern, keyPath) in intPatterns {
            if ballData[keyPath: keyPath] == nil {
                if let match = lower.range(of: pattern, options: .regularExpression) {
                    let matchText = String(lower[match])
                    let numbers = extractNumbers(from: matchText)
                    if let value = numbers.last {
                        ballData[keyPath: keyPath] = Int(value)
                    }
                }
            }
        }
    }
}

enum OCRError: LocalizedError {
    case invalidImage
    case recognitionFailed
    case noDataFound

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "Could not process the captured image."
        case .recognitionFailed:
            return "Text recognition failed. Please try again."
        case .noDataFound:
            return "No shot data found on screen. Make sure the simulator data is visible."
        }
    }
}
