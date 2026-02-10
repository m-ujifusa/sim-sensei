import SwiftUI

struct ChatBubbleView: View {
    let message: AnalysisMessage

    var body: some View {
        HStack {
            switch message.role {
            case .assistant:
                assistantBubble
                Spacer(minLength: 40)
            case .user:
                Spacer(minLength: 40)
                userBubble
            case .system:
                systemBubble
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }

    private var assistantBubble: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "figure.golf")
                .foregroundColor(.green)
                .font(.title3)
                .frame(width: 32, height: 32)
                .background(Color.green.opacity(0.2))
                .clipShape(Circle())

            Text(message.content)
                .font(.body)
                .foregroundColor(.white)
                .padding(12)
                .background(Color(.systemGray5).opacity(0.3))
                .cornerRadius(16)
        }
    }

    private var userBubble: some View {
        Text(message.content)
            .font(.body)
            .foregroundColor(.white)
            .padding(12)
            .background(Color.green.opacity(0.3))
            .cornerRadius(16)
    }

    private var systemBubble: some View {
        Text(message.content)
            .font(.caption)
            .foregroundColor(.gray)
            .frame(maxWidth: .infinity)
            .padding(8)
    }
}
