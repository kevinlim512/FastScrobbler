import SwiftUI

struct AppStorageSettingsPage: View {
    @State private var isRunningStorageMaintenance = false
    @State private var storageUsageSnapshot: StorageUsageSnapshot?
    @State private var storageMaintenanceAlertMessage: String?
    @State private var isDebugUnlocked = false

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    var body: some View {
        Form {
            Section {
                Button {
                    Task { await runStorageMaintenanceTapped() }
                } label: {
                    Label(
                        isRunningStorageMaintenance ? localized("Cleaning Up…") : localized("Trim Local Storage"),
                        systemImage: "externaldrive.badge.timemachine"
                    )
                    .fontWeight(.medium)
                    .foregroundStyle(isRunningStorageMaintenance ? .secondary : Color.accentColor)
                }
                .disabled(isRunningStorageMaintenance)
            }

            Section {
                storageUsageRow(title: "Backlog items", value: storageUsageSnapshot.map { "\($0.backlogCount)" })
                storageUsageRow(title: "Backlog storage", value: storageUsageSnapshot.map { byteCountText($0.backlogBytes) })
                storageUsageRow(title: "Scrobble log entries", value: storageUsageSnapshot.map { "\($0.scrobbleLogCount)" })
                storageUsageRow(title: "Scrobble log storage", value: storageUsageSnapshot.map { byteCountText($0.scrobbleLogBytes) })
                storageUsageRow(title: "Listening history state", value: storageUsageSnapshot.map { byteCountText($0.playbackHistoryStateBytes) })
                storageUsageRow(
                    title: "Recent tracks state",
                    value: storageUsageSnapshot.map { byteCountText($0.recentTracksStateBytes) }
                ) {
                    isDebugUnlocked = true
                }
            } footer: {
                Text(localized("FastScrobbler stores these data to optimise your scrobbling experience. FastScrobbler does NOT store these for data collection purposes."))
            }

            if isDebugUnlocked {
                Section {
                    NavigationLink(value: SettingsRoute.debug) {
                        Text("Debug")
                    }
                }
            }
        }
        .navigationTitle(localized("App Storage"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await refreshStorageUsageSnapshot()
        }
        .alert(localized("App Storage"), isPresented: Binding(
            get: { storageMaintenanceAlertMessage != nil },
            set: { isPresented in
                if !isPresented {
                    storageMaintenanceAlertMessage = nil
                }
            }
        )) {
            Button(localized("OK"), role: .cancel) {}
        } message: {
            Text(storageMaintenanceAlertMessage ?? "")
        }
    }

    @MainActor
    private func runStorageMaintenanceTapped() async {
        guard !isRunningStorageMaintenance else { return }
        isRunningStorageMaintenance = true
        defer { isRunningStorageMaintenance = false }

        await AppModel.shared.runStorageMaintenanceNow()
        await refreshStorageUsageSnapshot()
        storageMaintenanceAlertMessage = localized("Local storage cleanup finished.")
    }

    @MainActor
    private func refreshStorageUsageSnapshot() async {
        storageUsageSnapshot = await AppModel.shared.collectStorageUsageSnapshot()
    }

    private func storageUsageRow(title: String, value: String?, titleTapAction: (() -> Void)? = nil) -> some View {
        HStack {
            if let titleTapAction {
                Text(localized(title))
                    .onTapGesture(count: 3, perform: titleTapAction)
            } else {
                Text(localized(title))
            }
            Spacer()
            Text(value ?? localized("Loading…"))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private func byteCountText(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: max(0, bytes), countStyle: .file)
    }
}
