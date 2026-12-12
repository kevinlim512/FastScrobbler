import SwiftUI

struct ScrobbleControlsSettingsPage: View {
    private static let iosLockedProNavigationBadgeTrailingInset: CGFloat = 24
    private static let iosLockedProToggleBadgeTrailingInset: CGFloat = 75

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    @AppStorage(ProSettings.Keys.loveOnFavoriteEnabled, store: AppGroup.userDefaults) private var loveOnFavoriteEnabled = false
    @AppStorage(ProSettings.Keys.scrobbleThresholdIndex, store: AppGroup.userDefaults) private var scrobbleThresholdIndex = ProSettings.defaultScrobbleThresholdIndex
    @AppStorage(ProSettings.Keys.useAlbumArtistForScrobbling, store: AppGroup.userDefaults) private var useAlbumArtistForScrobbling = false
    @AppStorage(ProSettings.Keys.preventDuplicateScrobblesEnabled, store: AppGroup.userDefaults) private var preventDuplicateScrobblesEnabled = true
    @AppStorage(AppSettings.Keys.sendNowPlayingAutomaticallyEnabled, store: AppGroup.userDefaults) private var sendNowPlayingAutomaticallyEnabled = true

    @EnvironmentObject private var pro: ProPurchaseManager

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Prevent duplicate scrobbles", isOn: $preventDuplicateScrobblesEnabled)
                    Text("Avoids sending the same playback session more than once within a short time window.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Toggle("Send Now Playing status", isOn: $sendNowPlayingAutomaticallyEnabled)
                    Text("Display the currently playing track on your connected profile. Automatic scrobbles still work when this is off.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                scrobbleThresholdSlider()
                removeBracketsNavigationLink(target: .songTitles)
                removeBracketsNavigationLink(target: .albumTitles)
                textReplacementNavigationLink
                firstArtistOnlyNavigationLink
                Toggle(isOn: proLockedBoolBinding($loveOnFavoriteEnabled, unlockedDefault: false)) {
                    HStack {
                        Text("Love Apple Music favourites on Last.fm")
                            .foregroundStyle(pro.isPro ? .primary : .secondary)
                        Spacer()
                        proFeatureBadgePlaceholder
                    }
                }
                .disabled(!pro.isPro)
                .tint(proYellow)
                .overlay(alignment: .trailing) {
                    lockedProBadgeOverlay(trailingInset: Self.iosLockedProToggleBadgeTrailingInset)
                }
                Toggle(isOn: proLockedBoolBinding($useAlbumArtistForScrobbling, unlockedDefault: false)) {
                    HStack {
                        Text("Replace song artist with album artist when scrobbling")
                            .foregroundStyle(pro.isPro ? .primary : .secondary)
                        Spacer()
                        proFeatureBadgePlaceholder
                    }
                }
                .disabled(!pro.isPro)
                .tint(proYellow)
                .overlay(alignment: .trailing) {
                    lockedProBadgeOverlay(trailingInset: Self.iosLockedProToggleBadgeTrailingInset)
                }
            }
        }
        .navigationTitle("Scrobble Controls")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func scrobbleThresholdSlider() -> some View {
        let effectiveIndex = pro.isPro ? scrobbleThresholdIndex : ProSettings.defaultScrobbleThresholdIndex
        let percentText = ProSettings.scrobbleThresholdPercentText(index: effectiveIndex)
        let sliderValue = Binding<Double>(
            get: { Double(effectiveIndex) },
            set: {
                guard pro.isPro else { return }
                scrobbleThresholdIndex = Int($0.rounded())
            }
        )

        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(String.localizedStringWithFormat(localized("Scrobble at %@ of duration"), percentText))
                Spacer()
                lockedProInlineBadge
            }
            .foregroundStyle(pro.isPro ? .primary : .secondary)
            Slider(value: sliderValue, in: 0...Double(ProSettings.scrobbleThresholdOptions.count - 1), step: 1) {
                Text(localized("Scrobble threshold"))
            }
            .disabled(!pro.isPro)
            .tint(proYellow)
            .frame(maxWidth: .infinity)
            HStack {
                Text(localized("10%"))
                Spacer()
                Text(localized("25%"))
                Spacer()
                Text(localized("50%"))
                Spacer()
                Text(localized("75%"))
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private func removeBracketsNavigationLink(target: RemoveBracketsSettingsPage.Target) -> some View {
        let route: SettingsRoute
        let iconName: String
        switch target {
        case .songTitles:
            route = .removeBracketsFromSongTitles
            iconName = "parentheses"
        case .albumTitles:
            route = .removeBracketsFromAlbumTitles
            iconName = "parentheses"
        }
        return NavigationLink(value: route) {
            Label {
                HStack {
                    Text(target.settingsLabel)
                    Spacer()
                    proFeatureBadgePlaceholder
                }
            } icon: {
                SettingsIconBadge(systemImage: iconName, backgroundColor: .black, iconSize: 11)
            }
        }
        .overlay(alignment: .trailing) {
            lockedProBadgeOverlay(trailingInset: Self.iosLockedProNavigationBadgeTrailingInset)
        }
    }

    @ViewBuilder
    private var textReplacementNavigationLink: some View {
        NavigationLink(value: SettingsRoute.textReplacement) {
            Label {
                HStack {
                    Text(localized("Text replacement"))
                        .foregroundStyle(pro.isPro ? .primary : .secondary)
                    Spacer()
                    proFeatureBadgePlaceholder
                }
            } icon: {
                SettingsIconBadge(systemImage: "character.textbox", backgroundColor: .black, iconSize: 11)
            }
        }
        .disabled(!pro.isPro)
        .overlay(alignment: .trailing) {
            lockedProBadgeOverlay(trailingInset: Self.iosLockedProNavigationBadgeTrailingInset)
        }
    }

    @ViewBuilder
    private var firstArtistOnlyNavigationLink: some View {
        NavigationLink(value: SettingsRoute.firstArtistOnly) {
            Label {
                HStack {
                    Text(localized("Scrobble only the first credited artist"))
                    Spacer()
                    proFeatureBadgePlaceholder
                }
            } icon: {
                SettingsIconBadge(systemImage: "person.fill", backgroundColor: .black, iconSize: 11)
            }
        }
        .overlay(alignment: .trailing) {
            lockedProBadgeOverlay(trailingInset: Self.iosLockedProNavigationBadgeTrailingInset)
        }
    }

    @ViewBuilder
    private var lockedProInlineBadge: some View {
        if !pro.isPro {
            ProFeatureBadge()
        }
    }

    @ViewBuilder
    private var proFeatureBadgePlaceholder: some View {
        if !pro.isPro {
            ProFeatureBadge()
                .hidden()
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func lockedProBadgeOverlay(trailingInset: CGFloat) -> some View {
        if !pro.isPro {
            ProFeatureBadge()
                .allowsHitTesting(false)
                .padding(.trailing, trailingInset)
        }
    }

    private func proLockedBoolBinding(_ storage: Binding<Bool>, unlockedDefault: Bool) -> Binding<Bool> {
        Binding(
            get: { pro.isPro ? storage.wrappedValue : unlockedDefault },
            set: { newValue in
                guard pro.isPro else { return }
                storage.wrappedValue = newValue
            }
        )
    }
}
