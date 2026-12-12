import MediaPlayer
import SwiftUI

extension ContentView {
    @ViewBuilder
    var statusCard: some View {
#if os(iOS)
        if screenshotMode.isEnabled {
            VStack(alignment: .leading, spacing: 12) {
                singleStatusCard(service: .lastfm, isConnected: true)
                singleStatusCard(service: .listenbrainz, isConnected: true)
            }
        } else {
            normalStatusCard
        }
#else
        normalStatusCard
#endif
    }

    @ViewBuilder
    var normalStatusCard: some View {
        let hasLastFM = auth.sessionKey != nil
        let hasListenBrainz = listenBrainzAuth.isConnected

        if !hasLastFM && !hasListenBrainz {
            VStack(alignment: .leading, spacing: 12) {
                singleStatusCard(service: .lastfm, isConnected: false)
                singleStatusCard(service: .listenbrainz, isConnected: false)
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                if hasLastFM {
                    singleStatusCard(service: .lastfm, isConnected: true)
                }
                if hasListenBrainz {
                    singleStatusCard(service: .listenbrainz, isConnected: true)
                }
            }
        }
    }

    func singleStatusCard(service: ScrobbleService, isConnected: Bool) -> some View {
#if os(iOS)
        let isScreenshot = screenshotMode.isEnabled
        let pills = isScreenshot ? screenshotMode.serviceStatusPills : engine.statusPills(for: service)
#else
        let isScreenshot = false
        let pills = engine.statusPills(for: service)
#endif
        return VStack(alignment: .leading, spacing: 8) {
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
            if isScreenshot {
                Text(NSLocalizedString("Scrobbled.", comment: ""))
                    .font(.footnote)
                    .foregroundColor(.secondary)
            } else {
                engineStatusText(for: service)
                    .font(.footnote)
            }
            if !pills.isEmpty {
                HStack(spacing: 8) {
                    ForEach(pills) { pill in
                        statusPillView(pill)
                    }
                }
                .padding(.top, 2)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isConnected)
        .animation(.easeInOut(duration: 0.3), value: engine.statusText)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(contentCardBackground)
    }

    var trackCard: some View {
#if os(iOS)
        let isScreenshot = screenshotMode.isEnabled
        let effectiveTrack = isScreenshot ? screenshotMode.mockTrack : observer.track
        let isPlaying = isScreenshot ? true : (observer.playbackState == .playing)
#else
        let isScreenshot = false
        let effectiveTrack = observer.track
        let isPlaying = observer.playbackState == .playing
#endif
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Now Playing")
                    .font(.title2.weight(.semibold))
                Spacer()
#if os(iOS)
                Button {
                    isShowingFullscreenNowPlaying = true
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.headline.weight(.semibold))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(NSLocalizedString("Open Fullscreen Now Playing", comment: "")))
#endif
            }
            if let t = effectiveTrack {
                nowPlayingMetadata(for: t)
                if let d = t.durationSeconds, d > 0 {
                    VStack(spacing: 6) {
                        TrackPlaybackProgressView(
                            track: t,
                            engine: engine,
                            formatTime: formatTime,
                            overridePlayedSeconds: isScreenshot ? ScreenshotModeManager.playbackSeconds : nil
                        )
                        HStack(spacing: 32) {
                            Button {
                                guard !isScreenshot else { return }
                                prevBounce += 1
                                observer.skipToPreviousItem()
                            } label: {
                                Image(systemName: "backward.fill")
                                    .symbolEffect(.bounce, value: prevBounce)
                            }
                            .font(.title3)
                            Button {
                                guard !isScreenshot else { return }
                                observer.togglePlayPause()
                            } label: {
                                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                    .contentTransition(.symbolEffect(.replace.downUp))
                                    .scaleEffect(isPlaying ? 1.0 : 1.15)
                                    .animation(.spring(response: 0.25, dampingFraction: 0.45), value: isPlaying)
                                    .frame(width: 32, height: 32)
                            }
                            .font(.title)
                            Button {
                                guard !isScreenshot else { return }
                                nextBounce += 1
                                observer.skipToNextItem()
                            } label: {
                                Image(systemName: "forward.fill")
                                    .symbolEffect(.bounce, value: nextBounce)
                            }
                            .font(.title3)
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(.plain)
                        .foregroundStyle(.primary)
                        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: observer.playbackState)
                    }
                    .padding(.top, 12)
                }
            } else {
                Text("No track detected.")
            }
        }
        .animation(.easeInOut(duration: 0.3), value: effectiveTrack)
        .animation(.easeInOut(duration: 0.3), value: isPlaying)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(contentCardBackground)
#if os(iOS)
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onTapGesture {
            isShowingFullscreenNowPlaying = true
        }
#endif
    }

    @ViewBuilder
    func nowPlayingMetadata(for track: Track) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(track.title)
                .font(.body.weight(.bold))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.68)
                .multilineTextAlignment(.leading)

            Text(track.artist)
                .font(.body.weight(.semibold))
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
        let actionButtonHeight: CGFloat = 40
        let actionButtonSpacing: CGFloat = 12
#if os(iOS)
        let isScreenshot = screenshotMode.isEnabled
#else
        let isScreenshot = false
#endif
        let hasAnyAccount = auth.sessionKey != nil || listenBrainzAuth.isConnected
        let showLastFMProfile = isScreenshot || auth.sessionKey != nil
        let showListenBrainzProfile = isScreenshot || listenBrainzAuth.isConnected

        return VStack(spacing: 12) {
            Button {
                if let url = URL(string: "music://") {
                    openURL(url)
                }
            } label: {
                Label(NSLocalizedString("Open Music App", comment: ""), systemImage: "music.note")
                    .font(.body.weight(.bold))
                    .foregroundStyle(actionButtonForeground(ActionButtonPalette.openMusicForeground))
                    .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
            }
            .buttonStyle(.bordered)
            .pillButtonBorder()
            .tint(actionButtonTint(ActionButtonPalette.openMusic))
            .prominentButtonBackground(actionButtonFill(ActionButtonPalette.openMusicFill))
            .brightButtonBorder(actionButtonBorder(ActionButtonPalette.openMusicBorder))
            .buttonGlow(actionButtonTint(ActionButtonPalette.openMusic))

            HStack(spacing: actionButtonSpacing) {
                Button {
                    if engine.isUserPaused {
                        AppSettings.noteListeningHistoryRecoveryResumeNow()
                    }
                    engine.setUserPaused(!engine.isUserPaused)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: engine.isUserPaused ? "play.fill" : "pause.fill")
                        Text(engine.isUserPaused ? NSLocalizedString("Resume", comment: "") : NSLocalizedString("Pause", comment: ""))
                    }
                    .font(.body.weight(.bold))
                    .foregroundStyle(actionButtonForeground(engine.isUserPaused ? ActionButtonPalette.resumeForeground : ActionButtonPalette.scrobbleNowForeground))
                    .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                }
                .buttonStyle(.bordered)
                .pillButtonBorder()
                .tint(actionButtonTint(engine.isUserPaused ? ActionButtonPalette.resume : ActionButtonPalette.scrobbleNow))
                .prominentButtonBackground(actionButtonFill(engine.isUserPaused ? ActionButtonPalette.resumeFill : ActionButtonPalette.scrobbleNowFill))
                .brightButtonBorder(actionButtonBorder(engine.isUserPaused ? ActionButtonPalette.resumeBorder : ActionButtonPalette.scrobbleNowBorder))
                .buttonGlow(actionButtonTint(engine.isUserPaused ? ActionButtonPalette.resume : ActionButtonPalette.scrobbleNow))
                .disabled(!hasAnyAccount)

                if !hasAnyAccount {
                    Button {
                        isShowingSetup = true
                    } label: {
                        Label(NSLocalizedString("Sign In", comment: ""), systemImage: "person.crop.circle")
                            .font(.body.weight(.bold))
                            .foregroundStyle(actionButtonForeground(ActionButtonPalette.accountForeground))
                            .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .tint(actionButtonTint(ActionButtonPalette.account))
                    .prominentButtonBackground(actionButtonFill(ActionButtonPalette.accountFill))
                    .brightButtonBorder(actionButtonBorder(ActionButtonPalette.accountBorder))
                    .buttonGlow(actionButtonTint(ActionButtonPalette.account))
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
                        .font(.body.weight(.bold))
                        .foregroundStyle(actionButtonForeground(ActionButtonPalette.scrobbleNowForeground))
                        .frame(maxWidth: .infinity, minHeight: actionButtonHeight, alignment: .center)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .tint(actionButtonTint(ActionButtonPalette.scrobbleNow))
                    .prominentButtonBackground(actionButtonFill(ActionButtonPalette.scrobbleNowFill))
                    .brightButtonBorder(actionButtonBorder(ActionButtonPalette.scrobbleNowBorder))
                    .buttonGlow(actionButtonTint(ActionButtonPalette.scrobbleNow))
                }
            }

            if selectedScanButtonLocation == .homeTabActions {
                scanListeningHistoryButton
            }

            if showLastFMProfile {
                Button {
                    if let url = auth.freshProfileURL() ?? (isScreenshot ? URL(string: "https://www.last.fm") : nil) {
                        inAppBrowserURL = url
                    }
                } label: {
                    Label(NSLocalizedString("View Profile in Last.fm", comment: ""), systemImage: "person.circle")
                        .font(.body.weight(.bold))
                        .foregroundStyle(actionButtonForeground(ActionButtonPalette.accountForeground))
                        .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                }
                .buttonStyle(.bordered)
                .pillButtonBorder()
                .tint(actionButtonTint(ActionButtonPalette.account))
                .prominentButtonBackground(actionButtonFill(ActionButtonPalette.accountFill))
                .brightButtonBorder(actionButtonBorder(ActionButtonPalette.accountBorder))
                .buttonGlow(actionButtonTint(ActionButtonPalette.account))
                .disabled(!isScreenshot && auth.profileURL == nil)
            }

            if showListenBrainzProfile {
                Button {
                    if let url = listenBrainzAuth.freshProfileURL() ?? (isScreenshot ? URL(string: "https://listenbrainz.org") : nil) {
                        inAppBrowserURL = url
                    }
                } label: {
                    Label(NSLocalizedString("View Profile in ListenBrainz", comment: ""), systemImage: "waveform.path.ecg")
                        .font(.body.weight(.bold))
                        .foregroundStyle(actionButtonForeground(ActionButtonPalette.accountForeground))
                        .frame(maxWidth: .infinity, minHeight: actionButtonHeight)
                }
                .buttonStyle(.bordered)
                .pillButtonBorder()
                .tint(actionButtonTint(ActionButtonPalette.account))
                .prominentButtonBackground(actionButtonFill(ActionButtonPalette.accountFill))
                .brightButtonBorder(actionButtonBorder(ActionButtonPalette.accountBorder))
                .buttonGlow(actionButtonTint(ActionButtonPalette.account))
                .disabled(!isScreenshot && listenBrainzAuth.profileURL == nil)
            }

            if hasAnyAccount {
                Button {
                    isShowingManualScrobble = true
                } label: {
                    Label(NSLocalizedString("Manual Scrobble", comment: ""), systemImage: "plus.circle")
                        .font(.body.weight(.bold))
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
        .frame(maxWidth: .infinity, alignment: .center)
        .sheet(isPresented: $isShowingManualScrobble) {
            ManualScrobbleView()
        }
    }

    @ViewBuilder
    var scanListeningHistoryButton: some View {
        let isListeningHistoryScanDisabled = engine.isUserPaused || !canRunListeningHistoryScan || isScanningListeningHistory

        Button {
            Task { await runListeningHistoryScanFromHome(showsResultAlert: true) }
        } label: {
            HStack(alignment: .center, spacing: 8) {
                Image(systemName: "clock.arrow.circlepath")
                Text(isScanningListeningHistory ? NSLocalizedString("Scanning…", comment: "") : NSLocalizedString("Scan Listening History", comment: ""))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .allowsTightening(true)
            }
            .font(.body.weight(.bold))
            .foregroundStyle(actionButtonForeground(ActionButtonPalette.scrobbleNowForeground))
            .frame(maxWidth: .infinity, minHeight: Self.homeListeningHistoryButtonHeight, alignment: .center)
        }
        .buttonStyle(.bordered)
        .pillButtonBorder()
        .tint(actionButtonTint(ActionButtonPalette.scrobbleNow))
        .prominentButtonBackground(actionButtonFill(ActionButtonPalette.scrobbleNowFill, disabled: isListeningHistoryScanDisabled))
        .brightButtonBorder(actionButtonBorder(ActionButtonPalette.scrobbleNowBorder, disabled: isListeningHistoryScanDisabled))
        .buttonGlow(actionButtonTint(ActionButtonPalette.scrobbleNow))
        .disabled(isListeningHistoryScanDisabled)
        .transition(.opacity)
    }

    var scrobbleLogCard: some View {
        let recentScrobblesTopPadding: CGFloat = 6

        return VStack(alignment: .leading, spacing: 12) {
            Text("Recent Scrobbles")
                .font(.title2.weight(.semibold))

            if selectedScanButtonLocation == .recentScrobbles {
                scanListeningHistoryButton
                    .padding(.top, 6)
            }

            Toggle(isOn: autoScrobbleListeningHistoryBinding) {
                Text("Auto-scrobble Listening History")
                    .font(.body.weight(.semibold))
            }
                .tint(Color.accentColor)
                .padding(.vertical, 10)

            Divider()

            if scrobbleLog.entries.isEmpty {
                Text("No scrobbles yet.")
                    .foregroundColor(.secondary)
                    .padding(.top, recentScrobblesTopPadding)
            } else {
                let entries = groupedRecentScrobbleEntries(scrobbleLog.entries)
                VStack(spacing: 10) {
                    ForEach(entries) { entry in
                        ScrobbleLogRowView(
                            entry: entry.representativeEntry,
                            consecutivePlayCount: entry.count,
                            isLast: entry.id == entries.last?.id,
                            engine: engine
                        )
                    }
                }
                .padding(.top, recentScrobblesTopPadding)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(.easeInOut(duration: 0.25), value: listeningHistoryRequireConfirmationEnabled)
        .padding()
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
                text = text + segment.fontWeight(.bold).foregroundColor(Color.accentColor)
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
