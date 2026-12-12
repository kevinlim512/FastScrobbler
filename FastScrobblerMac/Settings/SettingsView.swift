import ServiceManagement
import SwiftUI

struct SettingsView: View {
    private static let repositoryURL = URL(string: "https://github.com/kevinlim512/FastScrobbler")!
    private static let redditURL = URL(string: "https://www.reddit.com/r/FastScrobbler/")!
    private static let redditSubmitURL = URL(string: "https://www.reddit.com/r/FastScrobbler/submit")!
    private static let writeReviewURL = URL(string: "https://apps.apple.com/app/id6759501541?action=write-review")!

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    private var appVersionString: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "7.0"
        return String.localizedStringWithFormat(localized("Version %@"), version)
    }

    @AppStorage(ProSettings.Keys.loveOnFavoriteEnabled, store: AppGroup.userDefaults) private var loveOnFavoriteEnabled = false
    @AppStorage(ProSettings.Keys.scrobbleThresholdIndex, store: AppGroup.userDefaults) private var scrobbleThresholdIndex = ProSettings.defaultScrobbleThresholdIndex
    @AppStorage(ProSettings.Keys.useAlbumArtistForScrobbling, store: AppGroup.userDefaults) private var useAlbumArtistForScrobbling = false
    @AppStorage(ProSettings.Keys.useFirstArtistOnlyForScrobbling, store: AppGroup.userDefaults) private var useFirstArtistOnlyForScrobbling = false
    @AppStorage(ProSettings.Keys.removeBracketsFromSongTitlesEnabled, store: AppGroup.userDefaults) private var removeBracketsFromSongTitlesEnabled = false
    @AppStorage(ProSettings.Keys.removeAllBracketsFromSongTitlesEnabled, store: AppGroup.userDefaults) private var removeAllBracketsFromSongTitlesEnabled = false
    @AppStorage(ProSettings.Keys.removeBracketsFromAlbumTitlesEnabled, store: AppGroup.userDefaults) private var removeBracketsFromAlbumTitlesEnabled = false
    @AppStorage(ProSettings.Keys.removeAllBracketsFromAlbumTitlesEnabled, store: AppGroup.userDefaults) private var removeAllBracketsFromAlbumTitlesEnabled = false
    @AppStorage(ProSettings.Keys.preventDuplicateScrobblesEnabled, store: AppGroup.userDefaults) private var preventDuplicateScrobblesEnabled = true
    @AppStorage(AppSettings.Keys.sendNowPlayingAutomaticallyEnabled, store: AppGroup.userDefaults) private var sendNowPlayingAutomaticallyEnabled = true
    @AppStorage(AppSettings.Keys.buttonThemeSelection) private var buttonThemeSelectionRawValue = ButtonTheme.colorful.rawValue

    @ObservedObject private var iCloudSync = ICloudSyncCoordinator.shared

    @EnvironmentObject private var auth: LastFMAuthManager
    @EnvironmentObject private var listenBrainzAuth: ListenBrainzAuthManager
    @EnvironmentObject private var engine: ScrobbleEngine
    @EnvironmentObject private var pro: ProPurchaseManager
    @EnvironmentObject private var appLanguage: AppLanguageStore
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    private enum ActiveAlert: Identifiable {
        case logoutConfirmation
        case resetConfirmation

        var id: String {
            switch self {
            case .logoutConfirmation:
                return "logoutConfirmation"
            case .resetConfirmation:
                return "resetConfirmation"
            }
        }
    }

    @State private var activeAlert: ActiveAlert?
    @State private var isSigningInToLastFM = false
    @State private var lastFMLoginErrorText: String?
    @State private var startAtLoginEnabled = MacStartAtLoginManager.isEnabled
    @State private var startAtLoginErrorText: String?
    @State private var isConfirmingReset = false
    @State private var isConfirmingSignOut = false
    @State private var isConfirmingListenBrainzSignOut = false
    @State private var isShowingListenBrainzConnectSheet = false
    @State private var isConfirmingICloudDeletion = false

    let onBack: (() -> Void)?
    let onOpenListenBrainzConnect: (() -> Void)?

    init(onBack: (() -> Void)? = nil, onOpenListenBrainzConnect: (() -> Void)? = nil) {
        self.onBack = onBack
        self.onOpenListenBrainzConnect = onOpenListenBrainzConnect
    }

    var body: some View {
        NavigationStack {
            settingsRootContent
                .navigationDestination(for: SettingsRoute.self) { route in
                    switch route {
                    case .removeBracketsFromSongTitles:
                        RemoveBracketsSettingsPage(target: .songTitles)
                    case .removeBracketsFromAlbumTitles:
                        RemoveBracketsSettingsPage(target: .albumTitles)
                    case .textReplacement:
                        TextReplacementSettingsPage()
                    case .firstArtistOnly:
                        FirstArtistOnlySettingsPage()
                    }
                }
        }
        .task {
            await auth.refreshUserInfoIfNeeded()
            await listenBrainzAuth.refreshUserInfoIfNeeded()
            await iCloudSync.refreshStatus()
            startAtLoginEnabled = MacStartAtLoginManager.isEnabled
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
            case .resetConfirmation:
                Alert(
                    title: Text(localized("Reset Settings?")),
                    message: Text(localized("This resets settings back to their initial values (your Last.fm and ListenBrainz accounts stay connected).")),
                    primaryButton: .destructive(Text(localized("Reset")), action: resetToInitialSettings),
                    secondaryButton: .cancel(Text(localized("Cancel")))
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
            Button(localized("OK"), role: .cancel) {}
        } message: {
            Text(lastFMLoginErrorText ?? "")
        }
        .sheet(isPresented: $isShowingListenBrainzConnectSheet) {
            ListenBrainzConnectSheet()
                .environmentObject(listenBrainzAuth)
        }
    }

    @ViewBuilder
    private var settingsRootContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(localized("Settings"))
                    .font(.title.weight(.bold))

                MacGeneralSettingsCard(
                    startAtLoginEnabled: $startAtLoginEnabled,
                    startAtLoginErrorText: $startAtLoginErrorText
                )

                MacScrobbleControlsSettingsCard()

                MacAccountSettingsCard(
                    isConfirmingSignOut: $isConfirmingSignOut,
                    isSigningInToLastFM: $isSigningInToLastFM,
                    lastFMLoginErrorText: $lastFMLoginErrorText
                )

                MacListenBrainzAccountCard(
                    isConfirmingListenBrainzSignOut: $isConfirmingListenBrainzSignOut,
                    isShowingListenBrainzConnectSheet: $isShowingListenBrainzConnectSheet,
                    onOpenListenBrainzConnect: onOpenListenBrainzConnect
                )

                MacICloudSyncSettingsCard(
                    isConfirmingICloudDeletion: $isConfirmingICloudDeletion
                )

                MacSupportSettingsCard(
                    isConfirmingReset: $isConfirmingReset,
                    onResetSettings: resetToInitialSettings
                )

                Text(appVersionString)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, -6)
            }
            .padding()
            .padding(.top, MacFloatingBarLayout.contentTopPadding)
        }
        .background(PagePalette.background)
        .overlay(alignment: .topLeading) {
            if onBack != nil {
                MacFloatingCircleButton(
                    systemImage: "chevron.left",
                    help: "Back",
                    accessibilityLabel: "Back",
                    action: {
                        if let onBack {
                            onBack()
                        } else {
                            dismiss()
                        }
                    }
                )
                .padding(.top, 10)
                .padding(.leading, 10)
            }
        }
    }

    private func performLogout() {
        auth.disconnect()
        engine.setUserPaused(false)
        engine.stop()
    }

    private func resetToInitialSettings() {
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
        defaults.removeObject(forKey: AppSettings.Keys.extendedListeningHistoryScanEnabled)
        defaults.removeObject(forKey: AppSettings.Keys.sendNowPlayingAutomaticallyEnabled)
        defaults.removeObject(forKey: AppSettings.Keys.buttonThemeSelection)
        defaults.removeObject(forKey: ProSettings.Keys.textReplacementRules)

        loveOnFavoriteEnabled = false
        scrobbleThresholdIndex = ProSettings.defaultScrobbleThresholdIndex
        preventDuplicateScrobblesEnabled = true
        useAlbumArtistForScrobbling = false
        useFirstArtistOnlyForScrobbling = false
        removeBracketsFromSongTitlesEnabled = false
        removeAllBracketsFromSongTitlesEnabled = false
        removeBracketsFromAlbumTitlesEnabled = false
        removeAllBracketsFromAlbumTitlesEnabled = false
        sendNowPlayingAutomaticallyEnabled = true
        buttonThemeSelectionRawValue = ButtonTheme.colorful.rawValue

        appLanguage.selection = .system
        Task { @MainActor in
            do {
                try MacStartAtLoginManager.setEnabled(false)
            } catch {
                startAtLoginErrorText = error.localizedDescription
            }
            startAtLoginEnabled = MacStartAtLoginManager.isEnabled
        }
    }
}
