#if canImport(MediaPlayer)
import MediaPlayer
#endif
import SwiftUI

extension ContentView {
    var statusCard: some View {
        let hasLastFM = auth.sessionKey != nil
        let hasListenBrainz = listenBrainzAuth.isConnected

        return VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
            if !hasLastFM && !hasListenBrainz {
                singleStatusCard(service: .lastfm, isConnected: false)
                singleStatusCard(service: .listenbrainz, isConnected: false)
            } else {
                if hasLastFM {
                    singleStatusCard(service: .lastfm, isConnected: true)
                }
                if hasListenBrainz {
                    singleStatusCard(service: .listenbrainz, isConnected: true)
                }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: hasLastFM)
        .animation(.easeInOut(duration: 0.3), value: hasListenBrainz)
        .animation(.easeInOut(duration: 0.3), value: engine.statusText)
    }

    func singleStatusCard(service: ScrobbleService, isConnected: Bool) -> some View {
        let pills = engine.statusPills(for: service)
        return VStack(alignment: .leading, spacing: Layout.statusLineSpacing) {
            Text(service.displayName)
                .font(.title2.weight(.semibold))
            if isConnected {
                Text("Signed in")
                    .font(.footnote)
                    .foregroundColor(.green)
            } else {
                Text("Not connected")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            engineStatusText(for: service)
                .font(.footnote)
            if !pills.isEmpty {
                HStack(spacing: 8) {
                    ForEach(pills) { pill in
                        statusPillView(pill)
                    }
                }
                .padding(.top, 2)
            }
            if let blocker = engine.autoScrobbleBlocker, (auth.sessionKey != nil || listenBrainzAuth.isConnected) {
                Text(blocker.statusText())
                    .font(.footnote)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.cardPadding)
        .background(contentCardBackground)
    }

    var trackCard: some View {
        VStack(alignment: .leading, spacing: Layout.trackCardSpacing) {
            HStack {
                Text("Now Playing")
                    .font(.title2.weight(.semibold))
                Spacer()
            }
            if let t = observer.track {
                nowPlayingMetadata(for: t)
                if let d = t.durationSeconds, d > 0 {
                    TrackPlaybackProgressView(track: t, engine: engine, formatTime: formatTime)
                        .padding(.top, Layout.progressTopPadding)
                } else if auth.sessionKey != nil || listenBrainzAuth.isConnected {
                    Text(NSLocalizedString("Auto-scrobble needs a stable playback duration and timestamp before it can submit automatically.", comment: ""))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                }
            } else {
                Text("No track detected.")
            }
        }
        .animation(.easeInOut(duration: 0.3), value: observer.track)
        .animation(.easeInOut(duration: 0.3), value: observer.playbackState)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.cardPadding)
        .background(contentCardBackground)
    }

    @ViewBuilder
    func nowPlayingMetadata(for track: Track) -> some View {
        VStack(alignment: .leading, spacing: Layout.nowPlayingLineSpacing) {
            Text(track.title)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.68)
                .multilineTextAlignment(.leading)

            Text(track.artist)
                .font(.body.weight(.medium))
                .foregroundStyle(.primary.opacity(0.82))
                .minimumScaleFactor(0.78)
                .multilineTextAlignment(.leading)

            if let album = track.album, !album.isEmpty {
                Text(album)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .minimumScaleFactor(0.78)
                    .multilineTextAlignment(.leading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    var controls: some View {
        let actionButtonHeight: CGFloat = 32
        let actionButtonSpacing: CGFloat = Layout.controlsSpacing
        let hasAnyAccount = auth.sessionKey != nil || listenBrainzAuth.isConnected

        return VStack(spacing: Layout.controlsSpacing) {
            HStack(spacing: actionButtonSpacing) {
                Button {
                    engine.setUserPaused(!engine.isUserPaused)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: engine.isUserPaused ? "play.fill" : "pause.fill")
                        Text(engine.isUserPaused ? NSLocalizedString("Resume", comment: "") : NSLocalizedString("Pause", comment: ""))
                    }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(actionButtonForeground(engine.isUserPaused ? ActionButtonPalette.resumeForeground : ActionButtonPalette.scrobbleNowForeground))
                    .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                }
                .buttonStyle(.bordered)
                .pillButtonBorder()
                .tint(actionButtonTint(engine.isUserPaused ? ActionButtonPalette.resume : ActionButtonPalette.scrobbleNow))
                .prominentButtonBackground(actionButtonFill(engine.isUserPaused ? ActionButtonPalette.resumeFill : ActionButtonPalette.scrobbleNowFill))
                .brightButtonBorder(actionButtonBorder(engine.isUserPaused ? ActionButtonPalette.resumeBorder : ActionButtonPalette.scrobbleNowBorder))
                .disabled(!hasAnyAccount)

                if !hasAnyAccount {
                    Button {
                        isShowingSettings = true
                    } label: {
                        Label(NSLocalizedString("Sign In", comment: ""), systemImage: "person.crop.circle")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(actionButtonForeground(ActionButtonPalette.accountForeground))
                            .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .tint(actionButtonTint(ActionButtonPalette.account))
                    .prominentButtonBackground(actionButtonFill(ActionButtonPalette.accountFill))
                    .brightButtonBorder(actionButtonBorder(ActionButtonPalette.accountBorder))
                } else {
                    Button {
                        Task { await engine.scrobbleNow(force: true) }
                    } label: {
                        HStack(alignment: .center, spacing: 8) {
                            Image(systemName: "memories.badge.plus")
                            Text(NSLocalizedString("Scrobble Now", comment: ""))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.6)
                                .allowsTightening(true)
                        }
                        .font(.body.weight(.semibold))
                        .foregroundStyle(actionButtonForeground(ActionButtonPalette.scrobbleNowForeground))
                        .frame(maxWidth: .infinity, minHeight: actionButtonHeight, alignment: .center)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .tint(actionButtonTint(ActionButtonPalette.scrobbleNow))
                    .prominentButtonBackground(actionButtonFill(ActionButtonPalette.scrobbleNowFill))
                    .brightButtonBorder(actionButtonBorder(ActionButtonPalette.scrobbleNowBorder))
                }
            }

            if hasAnyAccount {
                if auth.sessionKey != nil {
                    Button {
                        if let url = auth.freshProfileURL() {
                            openURL(url)
                        }
                    } label: {
                        Label(NSLocalizedString("View Profile in Last.fm", comment: ""), systemImage: "person.circle")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(actionButtonForeground(ActionButtonPalette.accountForeground))
                            .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .tint(actionButtonTint(ActionButtonPalette.account))
                    .prominentButtonBackground(actionButtonFill(ActionButtonPalette.accountFill))
                    .brightButtonBorder(actionButtonBorder(ActionButtonPalette.accountBorder))
                    .disabled(auth.profileURL == nil)
                }

                if listenBrainzAuth.isConnected {
                    Button {
                        if let url = listenBrainzAuth.freshProfileURL() {
                            openURL(url)
                        }
                    } label: {
                        Label(NSLocalizedString("View Profile in ListenBrainz", comment: ""), systemImage: "waveform.path.ecg")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(actionButtonForeground(ActionButtonPalette.accountForeground))
                            .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .tint(actionButtonTint(ActionButtonPalette.account))
                    .prominentButtonBackground(actionButtonFill(ActionButtonPalette.accountFill))
                    .brightButtonBorder(actionButtonBorder(ActionButtonPalette.accountBorder))
                    .disabled(listenBrainzAuth.profileURL == nil)
                }

                Button {
                    isShowingManualScrobble = true
                } label: {
                    Label(NSLocalizedString("Manual Scrobble", comment: ""), systemImage: "plus.circle")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(ActionButtonPalette.manualForeground)
                        .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                }
                .buttonStyle(.bordered)
                .pillButtonBorder()
                .tint(.clear)
                .prominentButtonBackground(.clear)
                .brightButtonBorder(ActionButtonPalette.manualForeground, showsShadow: false)
            }
        }
        .padding(.top, Layout.controlsTopPadding)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    @ViewBuilder
    var macAttentionBanner: some View {
        let hasAnyAccount = auth.sessionKey != nil || listenBrainzAuth.isConnected
        let isLoggedOut = !hasAnyAccount
        let isMediaLibraryPermissionOff = (permissions.mediaLibraryStatus != .authorized)
        let isMusicControlPermissionOff = (permissions.automationStatus != .authorized)
        if isLoggedOut || isMediaLibraryPermissionOff || isMusicControlPermissionOff {
            VStack(alignment: .leading, spacing: 10) {
                if isLoggedOut {
                    Label(
                        "You're signed out of Last.fm and ListenBrainz.",
                        systemImage: "person.crop.circle.badge.exclamationmark"
                    )
                    .font(.subheadline.weight(.semibold))
                }

                if isMusicControlPermissionOff {
                    Label(
                        "Music control permission is off. Enable it in System Settings → Privacy & Security → Automation.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                }

                if isMediaLibraryPermissionOff {
                    Label(
                        "Media Library permission is off. Request it here or enable it in System Settings → Privacy & Security.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                }

                HStack(spacing: 10) {
                    if isLoggedOut {
                        Button("Sign In") {
                            isShowingSettings = true
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    }

                    if permissions.mediaLibraryStatus == .notDetermined {
                        Button("Request Media Library Access") {
                            Task { @MainActor in
                                let status: MPMediaLibraryAuthorizationStatus = await withCheckedContinuation { cont in
                                    MPMediaLibrary.requestAuthorization { s in
                                        cont.resume(returning: s)
                                    }
                                }
                                await permissions.refreshNow(observer: observer)
                                guard status == .authorized else { return }
                                AppModel.shared.startIfNeeded()
                            }
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    } else if permissions.mediaLibraryStatus == .denied || permissions.mediaLibraryStatus == .restricted {
                        Button(NSLocalizedString("Open System Settings", comment: "")) {
                            if let mediaSettingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Media") {
                                openURL(mediaSettingsURL)
                            } else if let privacySettingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
                                openURL(privacySettingsURL)
                            }
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    }

                    if isMusicControlPermissionOff {
                        Button(musicControlActionTitle) {
                            handleMusicControlPermissionAction()
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    }

                    Spacer(minLength: 0)
                }
            }
            .foregroundStyle(.white)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.92), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(.white.opacity(0.18), lineWidth: 1)
            }
        }
    }

    var scrobbleLogCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Scrobbles")
                    .font(.title2.weight(.semibold))
                Spacer()
            }

            if scrobbleLog.entries.isEmpty {
                Text("No scrobbles yet.")
                    .foregroundColor(.secondary)
            } else {
                let entries = groupedRecentScrobbleEntries(scrobbleLog.entries)
                VStack(spacing: Layout.logRowSpacing) {
                    ForEach(entries) { entry in
                        ScrobbleLogRowView(
                            entry: entry.representativeEntry,
                            consecutivePlayCount: entry.count,
                            isLast: entry.id == entries.last?.id,
                            engine: engine
                        )
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Layout.cardPadding)
        .background(contentCardBackground)
    }


    func formatTime(_ seconds: TimeInterval) -> String {
        let s = Int(seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    func engineStatusText(for service: ScrobbleService) -> Text {
        let parts = engine.filteredStatusParts(for: service)

        guard !parts.isEmpty else {
            return Text("Engine: ")
        }

        var text = Text("Engine: ")
        for (idx, part) in parts.enumerated() {
            if idx > 0 { text = text + Text(" | ") }
            let segment = Text(part)
            if part == NSLocalizedString("error scrobbling", comment: "") {
                text = text + segment.fontWeight(.bold).foregroundColor(.red)
            } else {
                text = text + segment
            }
        }
        return text
    }

    @ViewBuilder
    func statusPillView(_ pill: ScrobbleEngine.ServiceStatusPill) -> some View {
        let tint: Color = {
            switch pill.style {
            case .success: return Color.green
            case .warning: return Color.orange
            case .neutral: return Color.secondary
            }
        }()
        let textColor: Color = {
            switch pill.style {
            case .success: return Color.green
            case .warning: return Color.orange
            case .neutral: return Color.primary.opacity(0.85)
            }
        }()
        Text(pill.text)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(textColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(tint.opacity(0.16))
            )
            .overlay(
                Capsule()
                    .stroke(tint.opacity(0.4), lineWidth: 1)
            )
    }

    @ViewBuilder
    func statusPillView(_ pill: String) -> some View {
        let isScrobbled = ScrobbleEngine.isScrobbledStatus(pill)
        let tint = isScrobbled ? Color.green : Color.secondary
        Text(pill)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(isScrobbled ? Color.green : Color.primary.opacity(0.85))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(tint.opacity(0.16))
            )
            .overlay(
                Capsule()
                    .stroke(tint.opacity(0.4), lineWidth: 1)
            )
    }

}

extension ContentView {
    @ViewBuilder
    var macModalOverlay: some View {
        let isPresented = (isShowingSetup || isShowingHelp || isShowingSettings || isShowingManualScrobble || isShowingListenBrainzConnect)
        if isPresented {
            ZStack {
                Color.black.opacity(0.18)
                    .ignoresSafeArea()
                    .onTapGesture {
                        // Don't let a backdrop tap dismiss onboarding — the user must complete setup.
                        if !isShowingSetup {
                            dismissMacModal()
                        }
                    }

                macModalContent
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(.primary.opacity(0.12), lineWidth: 0.5)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: .black.opacity(0.22), radius: 18, x: 0, y: 10)
                    .padding(12)
                    .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .transition(.opacity)
            .animation(.easeOut(duration: 0.15), value: isPresented)
        }
    }

    @ViewBuilder
    var macModalContent: some View {
        if isShowingSetup {
            SetupHelpView(
                mode: .onboarding,
                onOpenSettings: {
                    isShowingSetup = false
                    isShowingSettings = true
                },
                onOpenListenBrainzConnect: {
                    listenBrainzConnectReturnTarget = .setup
                    isShowingSetup = false
                    isShowingListenBrainzConnect = true
                }
            ) {
                hasSeenSetup = true
                isShowingSetup = false
                presentWhatsNewIfNeeded()
                Task { @MainActor in
                    AppModel.shared.startIfNeeded()
                }
            }
        } else if isShowingHelp {
            SetupHelpView(
                mode: .help,
                onOpenSettings: {
                    isShowingHelp = false
                    isShowingSettings = true
                },
                onOpenListenBrainzConnect: {
                    listenBrainzConnectReturnTarget = .help
                    isShowingHelp = false
                    isShowingListenBrainzConnect = true
                }
            ) {
                isShowingHelp = false
            }
        } else if isShowingSettings {
            SettingsView(
                onBack: { isShowingSettings = false },
                onOpenListenBrainzConnect: {
                    listenBrainzConnectReturnTarget = .settings
                    isShowingSettings = false
                    isShowingListenBrainzConnect = true
                }
            )
        } else if isShowingListenBrainzConnect {
            ListenBrainzConnectView(onBack: {
                isShowingListenBrainzConnect = false
                switch listenBrainzConnectReturnTarget {
                case .setup:
                    isShowingSetup = true
                case .help:
                    isShowingHelp = true
                case .settings:
                    isShowingSettings = true
                }
            })
        } else if isShowingManualScrobble {
            ManualScrobbleView(onBack: { isShowingManualScrobble = false })
        }
    }

    func dismissMacModal() {
        if isShowingListenBrainzConnect {
            isShowingListenBrainzConnect = false
            switch listenBrainzConnectReturnTarget {
            case .setup:
                isShowingSetup = true
            case .help:
                isShowingHelp = true
            case .settings:
                isShowingSettings = true
            }
        } else if isShowingSettings {
            isShowingSettings = false
        } else if isShowingHelp {
            isShowingHelp = false
        } else if isShowingManualScrobble {
            isShowingManualScrobble = false
        } else if isShowingSetup {
            // Keep onboarding visible until the setup requirements are actually satisfied.
            return
        }
    }
}
