import Foundation

class ShotHistoryManager: ObservableObject {
    static let shared = ShotHistoryManager()

    @Published var sessions: [ShotSession] = []
    private let storageKey = "shot_history"
    private let maxHistory = 50

    private init() {
        loadHistory()
    }

    func addSession(_ session: ShotSession) {
        sessions.insert(session, at: 0)
        if sessions.count > maxHistory {
            sessions = Array(sessions.prefix(maxHistory))
        }
        saveHistory()
    }

    func clearHistory() {
        sessions.removeAll()
        saveHistory()
    }

    func deleteSession(at offsets: IndexSet) {
        sessions.remove(atOffsets: offsets)
        saveHistory()
    }

    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([ShotSession].self, from: data) {
            sessions = decoded
        }
    }

    private func saveHistory() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(sessions) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
