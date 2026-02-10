import SwiftUI

struct AnalysisView: View {
    @ObservedObject var viewModel: AnalysisViewModel
    var onNewShot: () -> Void
    var onFollowUp: (String) -> Void

    @State private var followUpText = ""
    @FocusState private var isInputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Shot data summary bar
            if let shotData = viewModel.currentShotData {
                shotSummaryBar(shotData)
            }

            // Chat messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(viewModel.messages) { message in
                            ChatBubbleView(message: message)
                                .id(message.id)
                        }

                        if viewModel.isLoadingFollowUp {
                            HStack {
                                ProgressView()
                                    .tint(.green)
                                    .padding(.leading, 58)
                                Spacer()
                            }
                            .padding(.vertical, 8)
                            .id("loading")
                        }
                    }
                    .padding(.vertical, 12)
                }
                .onChange(of: viewModel.messages.count) { _ in
                    withAnimation {
                        if let lastMessage = viewModel.messages.last {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }

            Divider()
                .background(Color.gray.opacity(0.3))

            // Input bar
            inputBar
        }
        .background(Color.black)
    }

    private func shotSummaryBar(_ shotData: ShotData) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                if let club = shotData.clubType {
                    metricPill(label: "Club", value: club)
                }
                if let total = shotData.ballData.totalYards {
                    metricPill(label: "Total", value: "\(String(format: "%.0f", total)) yds")
                }
                if let carry = shotData.ballData.carryYards {
                    metricPill(label: "Carry", value: "\(String(format: "%.0f", carry)) yds")
                }
                if let ballSpeed = shotData.ballData.speedMph {
                    metricPill(label: "Ball Spd", value: "\(String(format: "%.0f", ballSpeed)) mph")
                }
                if let clubSpeed = shotData.clubData.speedMph {
                    metricPill(label: "Club Spd", value: "\(String(format: "%.0f", clubSpeed)) mph")
                }
                if let smash = shotData.clubData.smashFactor {
                    metricPill(label: "Smash", value: String(format: "%.2f", smash))
                }
                if let launch = shotData.ballData.launchAngleDeg {
                    metricPill(label: "Launch", value: "\(String(format: "%.1f", launch))\u{00B0}")
                }
                if let spin = shotData.ballData.backspinRpm {
                    metricPill(label: "Backspin", value: "\(spin) RPM")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(Color(.systemGray6).opacity(0.2))
    }

    private func metricPill(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.gray)
            Text(value)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.green)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color(.systemGray5).opacity(0.2))
        .cornerRadius(8)
    }

    private var inputBar: some View {
        HStack(spacing: 12) {
            Button {
                onNewShot()
            } label: {
                Image(systemName: "camera.fill")
                    .foregroundColor(.green)
                    .frame(width: 36, height: 36)
                    .background(Color.green.opacity(0.2))
                    .clipShape(Circle())
            }

            TextField("Ask about your shot...", text: $followUpText)
                .textFieldStyle(.plain)
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.systemGray5).opacity(0.2))
                .cornerRadius(20)
                .focused($isInputFocused)
                .onSubmit {
                    sendFollowUp()
                }

            Button {
                sendFollowUp()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundColor(followUpText.isEmpty ? .gray : .green)
            }
            .disabled(followUpText.isEmpty || viewModel.isLoadingFollowUp)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.black)
    }

    private func sendFollowUp() {
        let text = followUpText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        followUpText = ""
        isInputFocused = false
        onFollowUp(text)
    }
}
