import SwiftUI

struct MacICloudSyncSettingsCard: View {
    @ObservedObject private var iCloudSync = ICloudSyncCoordinator.shared
    @Binding var isConfirmingICloudDeletion: Bool

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    private var canDeleteICloudData: Bool {
        !iCloudSync.isBusy && (iCloudSync.isSyncEnabled || iCloudSync.hasCloudData)
    }

    private var macFormattedLastSynced: String? {
        guard let date = iCloudSync.lastSyncedAt else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(localized("iCloud Sync"))
                .font(.title3.weight(.semibold))

            Text(localized("Back up your FastScrobbler data to iCloud and keep it synced across your devices."))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Toggle(
                isOn: Binding(
                    get: { iCloudSync.isSyncEnabled },
                    set: { newValue in
                        Task { await setICloudSyncEnabled(newValue) }
                    }
                )
            ) {
                Text(localized("Sync with iCloud"))
            }
            .disabled(iCloudSync.isBusy || (!iCloudSync.isICloudAvailable && !iCloudSync.isSyncEnabled))

            if iCloudSync.isSyncEnabled {
                HStack(spacing: 12) {
                    Button {
                        Task { await syncNowTapped() }
                    } label: {
                        Label(localized("Sync Now"), systemImage: "arrow.triangle.2.circlepath")
                    }
                    .disabled(iCloudSync.isBusy || !iCloudSync.isICloudAvailable)

                    if iCloudSync.isBusy {
                        ProgressView()
                            .controlSize(.small)
                    } else if let lastSyncedText = macFormattedLastSynced {
                        Text(String(format: localized("Last synced: %@"), lastSyncedText))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if !iCloudSync.isICloudAvailable {
                Text(localized("iCloud is currently unavailable on this device."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if iCloudSync.isBusy && !iCloudSync.isSyncEnabled {
                ProgressView()
                    .controlSize(.small)
            } else if let error = iCloudSync.lastErrorMessage, !error.isEmpty {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            } else if let status = iCloudSync.statusMessage, !status.isEmpty {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Button(role: .destructive) {
                isConfirmingICloudDeletion = true
            } label: {
                Label(localized("Delete iCloud Data"), systemImage: "trash")
                    .foregroundStyle(canDeleteICloudData ? .red : .secondary)
            }
            .disabled(!canDeleteICloudData)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MacContentCardBackground())
        .confirmationDialog(
            localized("Delete iCloud Data?"),
            isPresented: $isConfirmingICloudDeletion,
            titleVisibility: .visible
        ) {
            Button(localized("Delete iCloud Data"), role: .destructive) {
                Task { await deleteICloudDataTapped() }
            }
            Button(localized("Cancel"), role: .cancel) {}
        } message: {
            Text(localized("This removes only the iCloud copy of your synced FastScrobbler data. Local data on this Mac stays intact, and iCloud sync will be turned off here."))
        }
    }

    private func syncNowTapped() async {
        do {
            try await iCloudSync.syncNow()
        } catch {}
    }

    private func setICloudSyncEnabled(_ isEnabled: Bool) async {
        if isEnabled {
            do {
                try await iCloudSync.enableSync()
            } catch {}
        } else {
            await iCloudSync.disableSync()
        }
    }

    private func deleteICloudDataTapped() async {
        do {
            try await iCloudSync.deleteCloudData()
        } catch {}
    }
}
