import SwiftUI

struct SettingsView: View {

    @Environment(\.dismiss) private var dismiss

    @State private var apiKey = ""
    @State private var showKey = false
    @State private var isSaved = false

    private let keyManager = APIKeyManager()

    var body: some View {
        NavigationStack {
            Form {
                apiKeySection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                apiKey = keyManager.apiKey
            }
        }
    }

    // MARK: - Sections

    private var apiKeySection: some View {
        Section {
            HStack {
                if showKey {
                    TextField("API Key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } else {
                    SecureField("API Key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Button {
                    showKey.toggle()
                } label: {
                    Image(systemName: showKey ? "eye.slash" : "eye")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Button {
                keyManager.apiKey = apiKey
                isSaved = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    isSaved = false
                }
            } label: {
                HStack {
                    Text("Save")
                    if isSaved {
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                }
            }
        } header: {
            Text("Claude API Key")
        } footer: {
            if keyManager.hasCustomKey {
                Text("Custom API key is set.")
            } else {
                Text("Using default API key. Enter your own key for personal use.")
            }
        }
    }
}

#Preview {
    SettingsView()
}
