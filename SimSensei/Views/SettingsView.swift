import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("claude_api_key") private var apiKey = ""
    @AppStorage("simulator_brand") private var selectedBrand = SimulatorBrand.uneekor.rawValue
    @State private var isValidatingKey = false
    @State private var keyValidationResult: Bool?
    @State private var tempAPIKey = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Simulator Brand", selection: $selectedBrand) {
                        ForEach(SimulatorBrand.allCases) { brand in
                            HStack {
                                Text(brand.rawValue)
                                if !brand.isSupported && brand != .autoDetect {
                                    Text("(Coming Soon)")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                            }
                            .tag(brand.rawValue)
                        }
                    }
                } header: {
                    Text("Simulator")
                } footer: {
                    if let brand = SimulatorBrand(rawValue: selectedBrand) {
                        Text(brand.description)
                    }
                }

                Section {
                    SecureField("sk-ant-...", text: $tempAPIKey)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .onAppear {
                            tempAPIKey = apiKey
                        }

                    Button {
                        validateAndSaveKey()
                    } label: {
                        HStack {
                            Text("Save & Validate Key")
                            Spacer()
                            if isValidatingKey {
                                ProgressView()
                            } else if let result = keyValidationResult {
                                Image(systemName: result ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(result ? .green : .red)
                            }
                        }
                    }
                    .disabled(tempAPIKey.isEmpty || isValidatingKey)
                } header: {
                    Text("Anthropic API Key")
                } footer: {
                    Text("Your API key is stored locally on this device. Get a key at console.anthropic.com")
                }

                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0 (MVP)")
                            .foregroundColor(.gray)
                    }
                    HStack {
                        Text("OCR Engine")
                        Spacer()
                        Text("Apple Vision")
                            .foregroundColor(.gray)
                    }
                    HStack {
                        Text("AI Model")
                        Spacer()
                        Text("Claude Sonnet")
                            .foregroundColor(.gray)
                    }
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func validateAndSaveKey() {
        isValidatingKey = true
        keyValidationResult = nil

        Task {
            let isValid = await ClaudeAPIService.validateAPIKey(tempAPIKey)
            await MainActor.run {
                isValidatingKey = false
                keyValidationResult = isValid
                if isValid {
                    apiKey = tempAPIKey
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
