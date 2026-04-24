import SwiftUI
import WidgetKit

struct ContentView: View {
    @State private var apiKey = ""
    @State private var apiSecret = ""
    @State private var selectedPeriod: Period = SnapshotStore.selectedPeriod
    @State private var status: StatusMessage = .idle
    @State private var isTesting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Trading212 Widget Setup")
                .font(.title2.bold())

            Text(
                "Your credentials are stored in the macOS Keychain "
                    + "and used only by the widget in Notification Center."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

            // MARK: Credentials
            VStack(alignment: .leading, spacing: 8) {
                Text("API Key").font(.caption).foregroundStyle(.secondary)
                SecureField("API Key", text: $apiKey)
                    .textFieldStyle(.roundedBorder)

                Text("API Secret").font(.caption).foregroundStyle(.secondary)
                SecureField("API Secret", text: $apiSecret)
                    .textFieldStyle(.roundedBorder)
            }

            // MARK: Display period
            VStack(alignment: .leading, spacing: 6) {
                Text("Display period").font(.caption).foregroundStyle(.secondary)
                Picker("Display period", selection: $selectedPeriod) {
                    ForEach(Period.allCases, id: \.self) { period in
                        Text(period.label).tag(period)
                    }
                }
                .pickerStyle(.segmented)
            }

            // MARK: Buttons
            HStack(spacing: 8) {
                Button("Save", action: save)
                    .buttonStyle(.borderedProminent)
                    .disabled(apiKey.isEmpty || apiSecret.isEmpty)

                Button("Test Connection") {
                    Task { await test() }
                }
                .disabled(apiKey.isEmpty || apiSecret.isEmpty || isTesting)

                if isTesting {
                    ProgressView().controlSize(.small)
                }

                Spacer()

                if KeychainHelper.read() != nil {
                    Button("Clear", role: .destructive, action: clear)
                }
            }

            statusView
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer()
        }
        .padding(20)
        .onAppear(perform: loadExisting)
    }

    // MARK: - Status

    private enum StatusMessage: Equatable {
        case idle
        case saved
        case testOk(String)
        case error(String)

        var text: String? {
            switch self {
            case .idle: return nil
            case .saved: return "Credentials saved. The widget will refresh shortly."
            case .testOk(let detail): return "Connected. " + detail
            case .error(let msg): return msg
            }
        }

        var color: Color {
            switch self {
            case .idle: return .clear
            case .saved, .testOk: return .green
            case .error: return .red
            }
        }
    }

    @ViewBuilder
    private var statusView: some View {
        if let text = status.text {
            Text(text)
                .font(.callout)
                .foregroundStyle(status.color)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Actions

    private func loadExisting() {
        if let creds = KeychainHelper.read() {
            apiKey = creds.apiKey
            apiSecret = creds.apiSecret
        }
        selectedPeriod = SnapshotStore.selectedPeriod
    }

    private func save() {
        do {
            try KeychainHelper.save(apiKey: apiKey, apiSecret: apiSecret)
            SnapshotStore.selectedPeriod = selectedPeriod
            status = .saved
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            status = .error("Could not save to Keychain: \(error.localizedDescription)")
        }
    }

    private func test() async {
        // Save credentials and period so T212API can read them from the Keychain.
        do {
            try KeychainHelper.save(apiKey: apiKey, apiSecret: apiSecret)
            SnapshotStore.selectedPeriod = selectedPeriod
        } catch {
            status = .error("Could not save to Keychain: \(error.localizedDescription)")
            return
        }

        isTesting = true
        defer { isTesting = false }

        do {
            let info = try await T212API.fetchAccountInfo()
            status = .testOk(
                "Total: \(info.formatted(info.totalValue))"
            )
            WidgetCenter.shared.reloadAllTimelines()
        } catch let err as T212Error {
            status = .error(err.errorDescription ?? "Unknown error")
        } catch {
            status = .error(error.localizedDescription)
        }
    }

    private func clear() {
        KeychainHelper.delete()
        apiKey = ""
        apiSecret = ""
        status = .idle
        WidgetCenter.shared.reloadAllTimelines()
    }
}

#Preview {
    ContentView()
}
