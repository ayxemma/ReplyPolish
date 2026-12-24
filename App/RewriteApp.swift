import SwiftUI

@main
struct RewriteApp: App {
    init() {
        RewriteSettings.migrate()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @AppStorage(SettingsKey.provider, store: SharedDefaults.store) private var providerID = Provider.defaultID
    @AppStorage(SettingsKey.baseURL, store: SharedDefaults.store) private var baseURL = Provider.find(Provider.defaultID).baseURL
    @AppStorage(SettingsKey.model, store: SharedDefaults.store) private var model = Provider.find(Provider.defaultID).model
    @AppStorage(SettingsKey.apiKey, store: SharedDefaults.store) private var apiKey = ""
    @AppStorage(SettingsKey.extra, store: SharedDefaults.store) private var extra = ""

    @State private var testText = "明天我可能晚点到，你们先开始吧"
    @State private var testContext = ""
    @State private var testTone: Tone = .polish
    @State private var testResult = ""
    @State private var testing = false

    private var provider: Provider { Provider.find(providerID) }

    var body: some View {
        NavigationStack {
            Form {
                Section("1. Turn on the keyboard") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Settings → General → Keyboard → Keyboards → Add New Keyboard → Rewrite.")
                        Text("Then tap Rewrite and turn on Allow Full Access. The keyboard needs it to reach the AI.")
                            .foregroundStyle(.secondary)
                    }
                    .font(.callout)
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                Section {
                    Picker("Service", selection: $providerID) {
                        ForEach(Provider.all) { Text($0.name).tag($0.id) }
                    }
                    SecureField("API key", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    LabeledContent("Model") {
                        TextField("model name", text: $model)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    LabeledContent("Base URL") {
                        TextField("https://…/v1", text: $baseURL)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                    }
                } header: {
                    Text("2. AI service")
                } footer: {
                    Text(provider.keyHint + " The key is stored only on this phone.")
                }

                Section {
                    TextField("e.g. I am texting friends, keep it casual", text: $extra, axis: .vertical)
                        .lineLimit(2...4)
                } header: {
                    Text("3. Your style (optional)")
                } footer: {
                    Text("Extra notes the AI follows for every rewrite.")
                }

                Section {
                    TextField("Message you're replying to (optional)", text: $testContext, axis: .vertical)
                        .lineLimit(1...4)
                    TextField("Type a message", text: $testText, axis: .vertical)
                        .lineLimit(2...5)
                    Picker("Style", selection: $testTone) {
                        ForEach(Tone.allCases) { Text($0.label).tag($0) }
                    }
                    Button {
                        runTest()
                    } label: {
                        HStack {
                            Text(testing ? "Rewriting…" : "Rewrite")
                            if testing { Spacer(); ProgressView() }
                        }
                    }
                    .disabled(testing)
                    if !testResult.isEmpty {
                        Text(testResult)
                            .textSelection(.enabled)
                            .accessibilityIdentifier("testResult")
                    }
                } header: {
                    Text("4. Try it")
                } footer: {
                    Text("In WeChat, copy the message you're replying to before you tap a style. The keyboard uses it as context.")
                }
            }
            .navigationTitle("Rewrite")
            .onChange(of: providerID) { _, newID in
                let p = Provider.find(newID)
                if p.id != "custom" {
                    baseURL = p.baseURL
                    model = p.model
                }
            }
        }
    }

    private func runTest() {
        testing = true
        testResult = ""
        Task {
            do {
                testResult = try await RewriteClient.rewrite(testText, tone: testTone, context: testContext)
            } catch {
                testResult = "⚠️ " + error.localizedDescription
            }
            testing = false
        }
    }
}
