import Foundation

struct BallData: Codable, Identifiable {
    let id: UUID
    var speedMph: Double?
    var launchAngleDeg: Double?
    var sideAngleDeg: Double?
    var sideAngleDirection: SideDirection?
    var backspinRpm: Int?
    var sidespinRpm: Int?
    var sidespinDirection: SideDirection?
    var carryYards: Double?
    var totalYards: Double?

    init(
        id: UUID = UUID(),
        speedMph: Double? = nil,
        launchAngleDeg: Double? = nil,
        sideAngleDeg: Double? = nil,
        sideAngleDirection: SideDirection? = nil,
        backspinRpm: Int? = nil,
        sidespinRpm: Int? = nil,
        sidespinDirection: SideDirection? = nil,
        carryYards: Double? = nil,
        totalYards: Double? = nil
    ) {
        self.id = id
        self.speedMph = speedMph
        self.launchAngleDeg = launchAngleDeg
        self.sideAngleDeg = sideAngleDeg
        self.sideAngleDirection = sideAngleDirection
        self.backspinRpm = backspinRpm
        self.sidespinRpm = sidespinRpm
        self.sidespinDirection = sidespinDirection
        self.carryYards = carryYards
        self.totalYards = totalYards
    }
}

struct ClubData: Codable, Identifiable {
    let id: UUID
    var speedMph: Double?
    var pathDeg: Double?
    var pathDirection: SideDirection?
    var faceAngleDeg: Double?
    var faceAngleDirection: SideDirection?
    var attackAngleDeg: Double?
    var smashFactor: Double?

    init(
        id: UUID = UUID(),
        speedMph: Double? = nil,
        pathDeg: Double? = nil,
        pathDirection: SideDirection? = nil,
        faceAngleDeg: Double? = nil,
        faceAngleDirection: SideDirection? = nil,
        attackAngleDeg: Double? = nil,
        smashFactor: Double? = nil
    ) {
        self.id = id
        self.speedMph = speedMph
        self.pathDeg = pathDeg
        self.pathDirection = pathDirection
        self.faceAngleDeg = faceAngleDeg
        self.faceAngleDirection = faceAngleDirection
        self.attackAngleDeg = attackAngleDeg
        self.smashFactor = smashFactor
    }
}

enum SideDirection: String, Codable {
    case left = "left"
    case right = "right"

    var abbreviation: String {
        switch self {
        case .left: return "L"
        case .right: return "R"
        }
    }
}

struct ShotData: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    var clubType: String?
    var ballData: BallData
    var clubData: ClubData
    var ocrConfidence: Double?

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        clubType: String? = nil,
        ballData: BallData = BallData(),
        clubData: ClubData = ClubData(),
        ocrConfidence: Double? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.clubType = clubType
        self.ballData = ballData
        self.clubData = clubData
        self.ocrConfidence = ocrConfidence
    }

    var extractedFieldCount: Int {
        var count = 0
        if ballData.speedMph != nil { count += 1 }
        if ballData.launchAngleDeg != nil { count += 1 }
        if ballData.sideAngleDeg != nil { count += 1 }
        if ballData.backspinRpm != nil { count += 1 }
        if ballData.sidespinRpm != nil { count += 1 }
        if ballData.carryYards != nil { count += 1 }
        if ballData.totalYards != nil { count += 1 }
        if clubData.speedMph != nil { count += 1 }
        if clubData.pathDeg != nil { count += 1 }
        if clubData.faceAngleDeg != nil { count += 1 }
        if clubData.attackAngleDeg != nil { count += 1 }
        if clubData.smashFactor != nil { count += 1 }
        return count
    }

    func toPromptText() -> String {
        var lines: [String] = []

        if let club = clubType {
            lines.append("Club: \(club)")
        }
        if let v = ballData.speedMph {
            lines.append("Ball Speed: \(String(format: "%.1f", v)) mph")
        }
        if let v = ballData.launchAngleDeg {
            lines.append("Launch Angle: \(String(format: "%.1f", v))\u{00B0}")
        }
        if let v = ballData.backspinRpm {
            lines.append("Backspin: \(v) RPM")
        }
        if let v = ballData.sidespinRpm {
            let dir = ballData.sidespinDirection?.rawValue ?? ""
            lines.append("Sidespin: \(v) RPM \(dir)")
        }
        if let v = ballData.sideAngleDeg {
            let dir = ballData.sideAngleDirection?.abbreviation ?? ""
            lines.append("Side Angle: \(dir) \(String(format: "%.1f", v))\u{00B0}")
        }
        if let v = ballData.carryYards {
            lines.append("Carry: \(String(format: "%.1f", v)) yards")
        }
        if let v = ballData.totalYards {
            lines.append("Total: \(String(format: "%.1f", v)) yards")
        }
        if let v = clubData.speedMph {
            lines.append("Club Speed: \(String(format: "%.1f", v)) mph")
        }
        if let v = clubData.pathDeg {
            let dir = clubData.pathDirection?.abbreviation ?? ""
            lines.append("Club Path: \(dir) \(String(format: "%.1f", v))\u{00B0}")
        }
        if let v = clubData.faceAngleDeg {
            let dir = clubData.faceAngleDirection?.abbreviation ?? ""
            lines.append("Face Angle: \(dir) \(String(format: "%.1f", v))\u{00B0}")
        }
        if let v = clubData.attackAngleDeg {
            lines.append("Attack Angle: \(String(format: "%.1f", v))\u{00B0}")
        }
        if let v = clubData.smashFactor {
            lines.append("Smash Factor: \(String(format: "%.2f", v))")
        }

        return lines.joined(separator: "\n")
    }
}

struct AnalysisMessage: Identifiable {
    let id: UUID
    let role: MessageRole
    let content: String
    let timestamp: Date

    init(id: UUID = UUID(), role: MessageRole, content: String, timestamp: Date = Date()) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
    }
}

enum MessageRole {
    case assistant
    case user
    case system
}

struct ShotSession: Identifiable, Codable {
    let id: UUID
    let shotData: ShotData
    let analysisText: String
    let timestamp: Date

    init(id: UUID = UUID(), shotData: ShotData, analysisText: String, timestamp: Date = Date()) {
        self.id = id
        self.shotData = shotData
        self.analysisText = analysisText
        self.timestamp = timestamp
    }
}
