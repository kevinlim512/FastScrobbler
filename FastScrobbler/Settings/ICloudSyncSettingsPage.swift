import SwiftUI

struct ICloudSyncSettingsPage: View {
    @ObservedObject private var iCloudSync = ICloudSyncCoordinator.shared
    @State private var isConfirmingICloudDeletion = false
    @State private var alertMessage: String?

    private var canDeleteICloudData: Bool {
        !iCloudSync.isBusy && (iCloudSync.isSyncEnabled || iCloudSync.hasCloudData)
    }

    private var canSyncNow: Bool {
        !iCloudSync.isBusy && iCloudSync.isICloudAvailable && iCloudSync.isSyncEnabled
    }

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    private var formattedLastSynced: String? {
        guard let date = iCloudSync.lastSyncedAt else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: Binding(
                    get: { iCloudSync.isSyncEnabled },
                    set: { newValue in
                        Task { await setICloudSyncEnabled(newValue) }
                    }
                )) {
                    Text(localized("Sync with iCloud"))
                }
                .disabled(iCloudSync.isBusy || (!iCloudSync.isICloudAvailable && !iCloudSync.isSyncEnabled))

                if iCloudSync.isSyncEnabled {
                    Button {
                        Task { await syncNowTapped() }
                    } label: {
                        HStack {
                            Label(localized("Sync Now"), systemImage: "arrow.triangle.2.circlepath")
                                .foregroundStyle(canSyncNow ? Color.accentColor : .secondary)
                            Spacer()
                            if iCloudSync.isBusy {
                                ProgressView()
                                    .controlSize(.small)
                            }
                        }
                    }
                    .disabled(!canSyncNow)
                }

                Button {
                    isConfirmingICloudDeletion = true
                } label: {
                    Label(localized("Delete iCloud Data"), systemImage: "trash")
                        .fontWeight(.medium)
                        .foregroundStyle(canDeleteICloudData ? Color.accentColor : .secondary)
                }
                .disabled(!canDeleteICloudData)
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text(localized("Back up your FastScrobbler data to iCloud and keep it synced across your devices."))

                    if !iCloudSync.isICloudAvailable {
                        Text(localized("iCloud is currently unavailable on this device."))
                    } else if iCloudSync.isBusy {
                        Text(localized("Syncing…"))
                    } else if let error = iCloudSync.lastErrorMessage, !error.isEmpty {
                        Text(error)
                            .foregroundStyle(.red)
                    } else if let status = iCloudSync.statusMessage, !status.isEmpty {
                        Text(status)
                    } else if let lastSyncedText = formattedLastSynced {
                        Text(String(format: localized("Last synced: %@"), lastSyncedText))
                    }
                }
            }
        }
        .navigationTitle(localized("iCloud Sync"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await iCloudSync.refreshStatus()
        }
        .alert(localized("iCloud Sync"), isPresented: Binding(
            get: { alertMessage != nil },
            set: { isPresented in
                if !isPresented {
                    alertMessage = nil
                }
            }
        )) {
            Button(localized("OK"), role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
        .alert(localized("Delete iCloud Data?"), isPresented: $isConfirmingICloudDeletion) {
            Button(localized("Delete iCloud Data"), role: .destructive) {
                Task { await deleteICloudDataTapped() }
            }
            Button(localized("Cancel"), role: .cancel) {}
        } message: {
            Text(localized("This removes only the iCloud copy of your synced FastScrobbler data. Local data on this iPhone stays intact, and iCloud sync will be turned off here."))
        }
    }

    @MainActor
    private func syncNowTapped() async {
        do {
            try await iCloudSync.syncNow()
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    @MainActor
    private func setICloudSyncEnabled(_ isEnabled: Bool) async {
        if isEnabled {
            do {
                try await iCloudSync.enableSync()
            } catch {
                alertMessage = error.localizedDescription
            }
        } else {
            await iCloudSync.disableSync()
        }
    }

    @MainActor
    private func deleteICloudDataTapped() async {
        do {
            try await iCloudSync.deleteCloudData()
        } catch {
            alertMessage = error.localizedDescription
        }
    }
}
