import SwiftUI

struct ListeningHistorySettingsPage: View {
    @AppStorage(AppSettings.Keys.extendedListeningHistoryScanEnabled, store: AppGroup.userDefaults) private var extendedListeningHistoryScanEnabled = false
    @AppStorage(AppSettings.Keys.listeningHistoryRequireConfirmationEnabled, store: AppGroup.userDefaults) private var listeningHistoryRequireConfirmationEnabled = true

    @EnvironmentObject private var auth: LastFMAuthManager
    @EnvironmentObject private var listenBrainzAuth: ListenBrainzAuthManager

    @Binding var activeAlert: SettingsActiveAlert?
    @Binding var isScanningListeningHistory: Bool
    @Binding var isShowingListeningHistoryReview: Bool

    private var hasAnyAccount: Bool {
        auth.sessionKey != nil || listenBrainzAuth.isConnected
    }

    private var autoScrobbleListeningHistoryBinding: Binding<Bool> {
        Binding(
            get: { !listeningHistoryRequireConfirmationEnabled },
            set: { isEnabled in
                let requireConfirmation = !isEnabled
                guard listeningHistoryRequireConfirmationEnabled != requireConfirmation else { return }
                listeningHistoryRequireConfirmationEnabled = requireConfirmation
                Task {
                    if isEnabled { isScanningListeningHistory = true }
                    defer { if isEnabled { isScanningListeningHistory = false } }
                    await AppModel.shared.handleListeningHistoryRequireConfirmationChanged(isEnabled: requireConfirmation)
                }
            }
        )
    }

    var body: some View {
        Form {
            Section {
                Button {
                    Task { await scanListeningHistoryTapped() }
                } label: {
                    Label {
                        Text(isScanningListeningHistory ? NSLocalizedString("Scanning…", comment: "") : NSLocalizedString("Scan Listening History", comment: ""))
                            .fontWeight(.medium)
                    } icon: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                    .foregroundStyle(hasAnyAccount ? .primary : .secondary)
                }
                .padding(.vertical, 8)
                .disabled(!hasAnyAccount || isScanningListeningHistory)

                Text(
                    listeningHistoryRequireConfirmationEnabled
                        ? (
                            extendedListeningHistoryScanEnabled
                                ? NSLocalizedString("Scan Listening History will add plays from the past 7 days to the review list.", comment: "")
                                : NSLocalizedString("Scan Listening History will add plays from the past 36 hours to the review list.", comment: "")
                        )
                        : (
                            extendedListeningHistoryScanEnabled
                                ? NSLocalizedString("Scan Listening History will import plays from the past 7 days.", comment: "")
                                : NSLocalizedString("Scan Listening History will import plays from the past 36 hours.", comment: "")
                        )
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }

            Section {
                NavigationLink(value: SettingsRoute.appleMusicAPI) {
                    Label {
                        Text(NSLocalizedString("Scrobble Recently Played from Apple Music API", comment: ""))
                    } icon: {
                        SettingsIconBadge(systemImage: "music.note", backgroundColor: Color.accentColor)
                    }
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Auto-scrobble Listening History", isOn: autoScrobbleListeningHistoryBinding)
                        .tint(Color.accentColor)
                    Text("When on, scans submit plays automatically. When off, scans add items to a review list in Home instead. This also applies to Recently Played API songs.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Extended History Scan", isOn: $extendedListeningHistoryScanEnabled)
                    Text("When off, \"Scan Listening History\" checks the past 36 hours. When on, \"Scan Listening History\" checks the past 7 days.\n\nAutomatic scans always check the past 36 hours and only run when \"Auto-scrobble Listening History\" is on.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                NavigationLink(value: SettingsRoute.scanButtonLocation) {
                    Text("Scan History Shortcut")
                }
            }
        }
        .navigationTitle("Listening History")
        .navigationBarTitleDisplayMode(.inline)
    }

    @MainActor
    private func scanListeningHistoryTapped() async {
        guard auth.sessionKey != nil || listenBrainzAuth.isConnected else { return }
        guard !isScanningListeningHistory else { return }
        isScanningListeningHistory = true
        defer { isScanningListeningHistory = false }

        let result = await AppModel.shared.runUserInitiatedListeningHistoryScan(
            allowExtendedLookback: true,
            allowSubmissionWhilePaused: true,
            bypassRecentTrackCooldown: true
        )
        if result.requiresConfirmation, result.pendingReviewCount > 0 {
            isShowingListeningHistoryReview = true
        } else {
            activeAlert = .listeningHistoryScanResult(
                message: listeningHistoryScanMessage(for: result)
            )
        }
    }
}
