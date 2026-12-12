import SwiftUI

struct SettingsView: View {
    typealias ActiveAlert = SettingsActiveAlert
    typealias SettingsRoute = FastScrobbler.SettingsRoute

    @EnvironmentObject private var auth: LastFMAuthManager
    @EnvironmentObject private var listenBrainzAuth: ListenBrainzAuthManager
    @EnvironmentObject private var engine: ScrobbleEngine
    @EnvironmentObject private var scrobbleLog: ScrobbleLogStore
    @EnvironmentObject private var pro: ProPurchaseManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isEmbeddedInTab) private var isEmbeddedInTab

    @State private var activeAlert: ActiveAlert?
    @State private var isSigningInToLastFM = false
    @State private var lastFMLoginErrorText: String?
    @State private var isScanningListeningHistory = false
    @State private var isShowingListenBrainzConnectSheet = false
    @State private var isShowingWhatsNew = false
    @State private var isShowingListeningHistoryReview = false
    @State private var navigationPath = NavigationPath()

    var isShowingSetup: Binding<Bool>?
    let scrollRequest: Binding<SettingsScrollRequest?>

    init(
        isShowingSetup: Binding<Bool>? = nil,
        scrollRequest: Binding<SettingsScrollRequest?> = .constant(nil)
    ) {
        self.isShowingSetup = isShowingSetup
        self.scrollRequest = scrollRequest
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollViewReader { proxy in
                settingsRootContent
                    .navigationDestination(for: SettingsRoute.self) { route in
                        switch route {
                        case .scrobbleControls:
                            ScrobbleControlsSettingsPage()
                        case .listeningHistory:
                            ListeningHistorySettingsPage(
                                activeAlert: $activeAlert,
                                isScanningListeningHistory: $isScanningListeningHistory,
                                isShowingListeningHistoryReview: $isShowingListeningHistoryReview
                            )
                        case .theme:
                            ThemeSettingsPage()
                        case .liveActivity:
                            LiveActivitySettingsPage()
                        case .account:
                            AccountSettingsPage(
                                activeAlert: $activeAlert,
                                isSigningInToLastFM: $isSigningInToLastFM,
                                lastFMLoginErrorText: $lastFMLoginErrorText,
                                isShowingListenBrainzConnectSheet: $isShowingListenBrainzConnectSheet
                            )
                        case .about:
                            AboutSettingsPage(isShowingWhatsNew: $isShowingWhatsNew)
                        case .advanced:
                            AdvancedSettingsPage(activeAlert: $activeAlert)
                        case .appStorage:
                            AppStorageSettingsPage()
                        case .icloudSync:
                            ICloudSyncSettingsPage()
                        case .appleMusicAPI:
                            AppleMusicAPISettingsPage()
                        case .debug:
                            DebugSettingsPage(isShowingSetup: isShowingSetup)
                        case .help:
                            SetupHelpView(mode: .help) {}
                        case .removeBracketsFromSongTitles:
                            RemoveBracketsSettingsPage(target: .songTitles)
                        case .removeBracketsFromAlbumTitles:
                            RemoveBracketsSettingsPage(target: .albumTitles)
                        case .textReplacement:
                            TextReplacementSettingsPage()
                        case .firstArtistOnly:
                            FirstArtistOnlySettingsPage()
                        case .proUpgrade:
                            ProUpgradeView()
                        case .scanButtonLocation:
                            ScanButtonLocationSettingsPage()
                        }
                    }
                    .navigationTitle("Settings")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        if !isEmbeddedInTab {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button {
                                    dismiss()
                                } label: {
                                    IOSCloseButtonLabel(style: .plain)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Close")
                            }
                        }
                    }
                    .task(id: scrollRequest.wrappedValue?.token) {
                        guard let scrollRequest = scrollRequest.wrappedValue else { return }
                        await Task.yield()
                        if scrollRequest.target == .listeningHistory {
                            navigationPath.append(SettingsRoute.listeningHistory)
                        }
                        self.scrollRequest.wrappedValue = nil
                    }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openHelp)) { _ in
            navigationPath = NavigationPath([SettingsRoute.help])
        }
        .task {
            await auth.refreshUserInfoIfNeeded()
            await listenBrainzAuth.refreshUserInfoIfNeeded()
        }
        .alert(item: $activeAlert) { alert in
            switch alert {
            case .logoutConfirmation:
                Alert(
                    title: Text(localized("Sign Out of Last.fm?")),
                    message: Text(localized("You'll need to sign in again to scrobble.")),
                    primaryButton: .destructive(Text(localized("Sign Out")), action: performLogout),
                    secondaryButton: .cancel(Text(localized("Cancel")))
                )
            case .listenBrainzLogoutConfirmation:
                Alert(
                    title: Text(localized("Sign Out of ListenBrainz?")),
                    message: Text(localized("You'll need to enter your token again to scrobble.")),
                    primaryButton: .destructive(Text(localized("Sign Out")), action: performListenBrainzLogout),
                    secondaryButton: .cancel(Text(localized("Cancel")))
                )
            case .resetConfirmation:
                Alert(
                    title: Text(localized("Reset Settings?")),
                    message: Text(localized("This resets settings back to their initial values (your Last.fm and ListenBrainz accounts stay connected).")),
                    primaryButton: .destructive(Text(localized("Reset")), action: resetToInitialSettings),
                    secondaryButton: .cancel(Text(localized("Cancel")))
                )
            case .listeningHistoryScanResult(let message):
                Alert(
                    title: Text(localized("Listening History")),
                    message: Text(message),
                    dismissButton: .default(Text(localized("OK")))
                )
            }
        }
        .alert("Couldn't sign in to Last.fm", isPresented: Binding(
            get: { lastFMLoginErrorText != nil },
            set: { isPresented in
                if !isPresented {
                    lastFMLoginErrorText = nil
                }
            }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(lastFMLoginErrorText ?? "")
        }
        .fullScreenCover(isPresented: $isShowingWhatsNew) {
            WhatsNewView {
                isShowingWhatsNew = false
            }
        }
        .sheet(isPresented: $isShowingListeningHistoryReview) {
            ListeningHistoryReviewView {
                scrobbleLog.reload()
                engine.start()
            }
            .environmentObject(auth)
            .environmentObject(scrobbleLog)
        }
        .sheet(isPresented: $isShowingListenBrainzConnectSheet) {
            ListenBrainzConnectSheet()
                .environmentObject(listenBrainzAuth)
        }
    }

    @ViewBuilder
    private var settingsRootContent: some View {
        Form {
            Section {
                if pro.isPro {
                    NavigationLink(value: SettingsRoute.proUpgrade) {
                        Label {
                            Text("View Pro features")
                        } icon: {
                            SettingsIconBadge(systemImage: "star.square.fill", backgroundColor: proYellow, foregroundColor: .black, iconSize: 14)
                        }
                    }
                } else {
                    proUpgradeBannerRow
                }

                NavigationLink(value: SettingsRoute.help) {
                    Label {
                        Text("Help")
                    } icon: {
                        SettingsIconBadge(systemImage: "questionmark.circle", backgroundColor: .blue)
                    }
                }
            }

            Section {
                NavigationLink(value: SettingsRoute.scrobbleControls) {
                    Label {
                        Text("Scrobble Controls")
                    } icon: {
                        SettingsIconBadge(systemImage: "slider.horizontal.3", backgroundColor: darkOrange)
                    }
                }

                NavigationLink(value: SettingsRoute.listeningHistory) {
                    Label {
                        Text("Listening History")
                    } icon: {
                        SettingsIconBadge(systemImage: "clock.arrow.circlepath", backgroundColor: scrobbleNowPurple)
                    }
                }
                .id(SettingsScrollTarget.listeningHistory.anchorID)

                NavigationLink(value: SettingsRoute.theme) {
                    Label {
                        Text("Theme")
                    } icon: {
                        SettingsIconBadge(systemImage: "circle.lefthalf.filled", backgroundColor: .black)
                    }
                }

                NavigationLink(value: SettingsRoute.liveActivity) {
                    Label {
                        Text("Live Activity")
                    } icon: {
                        SettingsIconBadge(systemImage: "clock.badge", backgroundColor: .blue)
                    }
                }
            }

            Section {
                NavigationLink(value: SettingsRoute.account) {
                    Label {
                        Text("Account")
                    } icon: {
                        SettingsIconBadge(systemImage: "person.circle", backgroundColor: Color.accentColor)
                    }
                }

                NavigationLink(value: SettingsRoute.about) {
                    Label {
                        Text("About")
                    } icon: {
                        SettingsIconBadge(systemImage: "info.circle", backgroundColor: Color(white: 0.45))
                    }
                }
            }

            Section {
                NavigationLink(value: SettingsRoute.advanced) {
                    Label {
                        Text("Advanced")
                    } icon: {
                        SettingsIconBadge(systemImage: "gearshape", backgroundColor: Color(white: 0.22))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var proUpgradeBannerRow: some View {
        Button {
            navigationPath.append(SettingsRoute.proUpgrade)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "star.square.fill")
                Text("Upgrade to Pro")
                    .fontWeight(.bold)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
            }
            .foregroundStyle(Color.black)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(proYellow)
    }

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    private func performLogout() {
        auth.disconnect()
        engine.setUserPaused(false)
        engine.stop()
    }

    private func performListenBrainzLogout() {
        listenBrainzAuth.disconnect()
    }

    private func resetToInitialSettings() {
        UserDefaults.standard.removeObject(forKey: LiveActivityManager.enabledDefaultsKey)
        UserDefaults.standard.removeObject(forKey: LiveActivityManager.compactModeDefaultsKey)
        UserDefaults.standard.removeObject(forKey: AppSettings.Keys.themeSelection)
        UserDefaults.standard.removeObject(forKey: AppSettings.Keys.buttonThemeSelection)
        Task { @MainActor in
            await LiveActivityManager.shared.stop()
        }

        let defaults = AppGroup.userDefaults
        defaults.removeObject(forKey: ProSettings.Keys.loveOnFavoriteEnabled)
        defaults.removeObject(forKey: ProSettings.Keys.scrobbleThresholdIndex)
        defaults.removeObject(forKey: ProSettings.Keys.useAlbumArtistForScrobbling)
        defaults.removeObject(forKey: ProSettings.Keys.useFirstArtistOnlyForScrobbling)
        defaults.removeObject(forKey: ProSettings.Keys.firstArtistOnlyIgnoredArtists)
        defaults.removeObject(forKey: ProSettings.Keys.removeBracketsFromSongTitlesEnabled)
        defaults.removeObject(forKey: ProSettings.Keys.removeAllBracketsFromSongTitlesEnabled)
        defaults.removeObject(forKey: ProSettings.Keys.removeBracketsFromSongTitleKeywords)
        defaults.removeObject(forKey: ProSettings.Keys.removeBracketsFromAlbumTitlesEnabled)
        defaults.removeObject(forKey: ProSettings.Keys.removeAllBracketsFromAlbumTitlesEnabled)
        defaults.removeObject(forKey: ProSettings.Keys.removeBracketsFromAlbumTitleKeywords)
        defaults.removeObject(forKey: ProSettings.Keys.preventDuplicateScrobblesEnabled)
        defaults.removeObject(forKey: AppSettings.Keys.scrobbleAppleMusicAPIEnabled)
        defaults.removeObject(forKey: AppSettings.Keys.scrobbleOnlyNonLibraryAppleMusicAPITracks)
        defaults.removeObject(forKey: AppSettings.Keys.extendedListeningHistoryScanEnabled)
        defaults.removeObject(forKey: AppSettings.Keys.listeningHistoryRequireConfirmationEnabled)
        defaults.removeObject(forKey: AppSettings.Keys.listeningHistoryResumeRecoveryCutoffDate)
        defaults.removeObject(forKey: AppSettings.Keys.sendNowPlayingAutomaticallyEnabled)
        defaults.removeObject(forKey: ProSettings.Keys.textReplacementRules)
        AppleMusicRecentTracksImporter.shared.resetState()
        ListeningHistoryReviewStore.shared.clear()
    }
}
