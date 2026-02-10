import SwiftUI

struct ShotHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var historyManager = ShotHistoryManager.shared

    var body: some View {
        NavigationStack {
            Group {
                if historyManager.sessions.isEmpty {
                    emptyState
                } else {
                    sessionList
                }
            }
            .navigationTitle("Shot History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if !historyManager.sessions.isEmpty {
                        Button("Clear All", role: .destructive) {
                            historyManager.clearHistory()
                        }
                        .foregroundColor(.red)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 48))
                .foregroundColor(.gray)
            Text("No shots analyzed yet")
                .font(.title3)
                .foregroundColor(.gray)
            Text("Capture a simulator screen to get started")
                .font(.subheadline)
                .foregroundColor(.gray.opacity(0.7))
        }
    }

    private var sessionList: some View {
        List {
            ForEach(historyManager.sessions) { session in
                ShotHistoryRow(session: session)
            }
            .onDelete { offsets in
                historyManager.deleteSession(at: offsets)
            }
        }
        .listStyle(.insetGrouped)
    }
}

struct ShotHistoryRow: View {
    let session: ShotSession

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                if let club = session.shotData.clubType {
                    Text(club)
                        .font(.headline)
                } else {
                    Text("Unknown Club")
                        .font(.headline)
                        .foregroundColor(.gray)
                }

                Spacer()

                Text(session.timestamp, style: .relative)
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            // Key metrics row
            HStack(spacing: 16) {
                if let total = session.shotData.ballData.totalYards {
                    metricLabel("Total", value: "\(String(format: "%.0f", total)) yds")
                }
                if let ballSpeed = session.shotData.ballData.speedMph {
                    metricLabel("Ball Spd", value: "\(String(format: "%.0f", ballSpeed))")
                }
                if let smash = session.shotData.clubData.smashFactor {
                    metricLabel("Smash", value: String(format: "%.2f", smash))
                }
            }

            Text(session.analysisText)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(3)
        }
        .padding(.vertical, 4)
    }

    private func metricLabel(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.green)
        }
    }
}

#Preview {
    ShotHistoryView()
}
