import MediaPlayer
import SwiftUI
#if canImport(SafariServices) && canImport(UIKit)
import SafariServices
#endif
#if canImport(WebKit)
import WebKit
#endif

struct ContentView: View {
    static let homeListeningHistoryButtonHeight: CGFloat = 44
    static let listeningHistoryConfirmationButtonHeight: CGFloat = 50

    private enum Keys {
        static let hasSeenSetup = "FastScrobbler.Setup.hasSeen"
    }

    enum ActionButtonPalette {
        static let cardBackgroundOverlay = dynamicColor(
            light: UIColor(white: 0.97, alpha: 0.85),
            dark: UIColor(white: 0.10, alpha: 0.86)
        )
        static let cardBorder = dynamicColor(
            light: UIColor(white: 0.0, alpha: 0.10),
            dark: UIColor(white: 1.0, alpha: 0.16)
        )
        static let openMusic = dynamicColor(
            light: UIColor(red: 0.88, green: 0.45, blue: 0.50, alpha: 1.0),
            dark: UIColor(red: 0.92, green: 0.54, blue: 0.60, alpha: 1.0)
        )
        static let openMusicForeground = dynamicColor(
            light: UIColor(red: 0.54, green: 0.21, blue: 0.25, alpha: 1.0),
            dark: UIColor(red: 0.95, green: 0.82, blue: 0.84, alpha: 1.0)
        )
        static let openMusicBorder = dynamicColor(
            light: UIColor(red: 0.78, green: 0.28, blue: 0.34, alpha: 1.0),
            dark: UIColor(red: 0.84, green: 0.36, blue: 0.42, alpha: 1.0)
        )
        static let openMusicFill = dynamicColor(
            light: UIColor(red: 0.95, green: 0.84, blue: 0.86, alpha: 0.18),
            dark: UIColor(red: 0.56, green: 0.30, blue: 0.34, alpha: 0.28)
        )
        static let resume = dynamicColor(
            light: UIColor(red: 0.22, green: 0.88, blue: 0.42, alpha: 1.0),
            dark: UIColor(red: 0.34, green: 0.96, blue: 0.53, alpha: 1.0)
        )
        static let resumeForeground = dynamicColor(
            light: UIColor(red: 0.10, green: 0.44, blue: 0.21, alpha: 1.0),
            dark: UIColor(red: 0.76, green: 0.95, blue: 0.81, alpha: 1.0)
        )
        static let resumeBorder = dynamicColor(
            light: UIColor(red: 0.00, green: 0.72, blue: 0.20, alpha: 1.0),
            dark: UIColor(red: 0.00, green: 0.84, blue: 0.31, alpha: 1.0)
        )
        static let resumeFill = dynamicColor(
            light: UIColor(red: 0.82, green: 0.94, blue: 0.85, alpha: 0.20),
            dark: UIColor(red: 0.16, green: 0.40, blue: 0.23, alpha: 0.30)
        )
        static let scrobbleNow = dynamicColor(
            light: UIColor(red: 0.73, green: 0.42, blue: 0.82, alpha: 1.0),
            dark: UIColor(red: 0.79, green: 0.52, blue: 0.86, alpha: 1.0)
        )
        static let scrobbleNowForeground = dynamicColor(
            light: UIColor(red: 0.42, green: 0.27, blue: 0.49, alpha: 1.0),
            dark: UIColor(red: 0.88, green: 0.82, blue: 0.93, alpha: 1.0)
        )
        static let scrobbleNowBorder = dynamicColor(
            light: UIColor(red: 0.58, green: 0.28, blue: 0.72, alpha: 1.0),
            dark: UIColor(red: 0.66, green: 0.36, blue: 0.78, alpha: 1.0)
        )
        static let scrobbleNowFill = dynamicColor(
            light: UIColor(red: 0.90, green: 0.84, blue: 0.94, alpha: 0.18),
            dark: UIColor(red: 0.38, green: 0.28, blue: 0.48, alpha: 0.28)
        )
        static let account = dynamicColor(
            light: UIColor(red: 0.34, green: 0.62, blue: 0.86, alpha: 1.0),
            dark: UIColor(red: 0.42, green: 0.70, blue: 0.90, alpha: 1.0)
        )
        static let accountForeground = dynamicColor(
            light: UIColor(red: 0.21, green: 0.34, blue: 0.50, alpha: 1.0),
            dark: UIColor(red: 0.80, green: 0.89, blue: 0.96, alpha: 1.0)
        )
        static let monochromeForeground = dynamicColor(
            light: UIColor(white: 0.0, alpha: 1.0),
            dark: UIColor(white: 1.0, alpha: 1.0)
        )
        static let monochromeFill = dynamicColor(
            light: UIColor(white: 0.62, alpha: 1.0),
            dark: UIColor(white: 0.52, alpha: 1.0)
        )
        static let monochromeDisabledFill = dynamicColor(
            light: UIColor(white: 0.72, alpha: 1.0),
            dark: UIColor(white: 0.42, alpha: 1.0)
        )
        static let red = dynamicColor(
            light: UIColor(red: 0.88, green: 0.26, blue: 0.28, alpha: 1.0),
            dark: UIColor(red: 0.94, green: 0.38, blue: 0.40, alpha: 1.0)
        )
        static let redForeground = dynamicColor(
            light: UIColor(red: 0.54, green: 0.16, blue: 0.18, alpha: 1.0),
            dark: UIColor(red: 0.96, green: 0.82, blue: 0.84, alpha: 1.0)
        )
        static let redBorder = dynamicColor(
            light: UIColor(red: 0.78, green: 0.24, blue: 0.26, alpha: 1.0),
            dark: UIColor(red: 0.86, green: 0.34, blue: 0.36, alpha: 1.0)
        )
        static let redFill = dynamicColor(
            light: UIColor(red: 0.95, green: 0.82, blue: 0.84, alpha: 0.20),
            dark: UIColor(red: 0.56, green: 0.24, blue: 0.26, alpha: 0.30)
        )
        static let redDisabledFill = dynamicColor(
            light: UIColor(red: 0.95, green: 0.82, blue: 0.84, alpha: 0.10),
            dark: UIColor(red: 0.56, green: 0.24, blue: 0.26, alpha: 0.15)
        )
        static let accountBorder = dynamicColor(
            light: UIColor(red: 0.24, green: 0.48, blue: 0.72, alpha: 1.0),
            dark: UIColor(red: 0.30, green: 0.56, blue: 0.78, alpha: 1.0)
        )
        static let accountFill = dynamicColor(
            light: UIColor(red: 0.84, green: 0.90, blue: 0.96, alpha: 0.18),
            dark: UIColor(red: 0.22, green: 0.34, blue: 0.48, alpha: 0.28)
        )
        static let manualForeground = dynamicColor(
            light: UIColor(white: 0.08, alpha: 1.0),
            dark: UIColor(white: 0.92, alpha: 1.0)
        )
        static let manualFill = dynamicColor(
            light: UIColor(white: 1.0, alpha: 0.60),
            dark: UIColor(white: 0.16, alpha: 0.70)
        )
        static let disabledFill = dynamicColor(
            light: UIColor(white: 1.0, alpha: 0.52),
            dark: UIColor(white: 0.20, alpha: 0.64)
        )

        private static func dynamicColor(light: UIColor, dark: UIColor) -> Color {
            Color(
                UIColor { traits in
                    traits.userInterfaceStyle == .dark ? dark : light
                }
            )
        }
    }

    @EnvironmentObject var auth: LastFMAuthManager
    @EnvironmentObject var listenBrainzAuth: ListenBrainzAuthManager
    @EnvironmentObject var observer: AppleMusicNowPlayingObserver
    @EnvironmentObject var engine: ScrobbleEngine
    @EnvironmentObject var scrobbleLog: ScrobbleLogStore
    @EnvironmentObject var pro: ProPurchaseManager
#if os(iOS)
    @ObservedObject var screenshotMode = ScreenshotModeManager.shared
#endif

    @Environment(\.openURL) var openURL
    @Environment(\.scenePhase) var scenePhase
    @Environment(\.horizontalSizeClass) var horizontalSizeClass

    @AppStorage(Keys.hasSeenSetup) var hasSeenSetup = false
    @AppStorage(AppSettings.Keys.listeningHistoryRequireConfirmationEnabled, store: AppGroup.userDefaults) var listeningHistoryRequireConfirmationEnabled = true
    @AppStorage(AppSettings.Keys.themeSelection) var themeSelectionRawValue = AppTheme.system.rawValue
    @AppStorage(AppSettings.Keys.buttonThemeSelection) var buttonThemeSelectionRawValue = ButtonTheme.colorful.rawValue
    @AppStorage(AppSettings.Keys.scanButtonLocation) var scanButtonLocationRawValue = ScanButtonLocation.recentScrobbles.rawValue

    @State var lastScrobbleLogRefreshDate: Date = .distantPast
    @State var errorText: String?
    @State var listeningHistoryAlertMessage: String?
    @State var isShowingSetup = false
    @State var isShowingWhatsNew = false
    @State var isShowingSettings = false
    @State var isShowingManualScrobble = false
    @State var isShowingListeningHistoryReview = false
    @State var isShowingFullscreenNowPlaying = false
    @State var isScanningListeningHistory = false
    @State var isHandlingPendingListeningHistoryLaunchRequest = false
    @State var settingsScrollRequest: SettingsScrollRequest?

    @State var inAppBrowserURL: URL?
    @State var prevBounce = 0
    @State var nextBounce = 0

    enum Tab { case home, settings }
    @State var selectedTab: Tab = .home

    var autoScrobbleListeningHistoryBinding: Binding<Bool> {
        Binding(
            get: { !listeningHistoryRequireConfirmationEnabled },
            set: { isEnabled in
                let requireConfirmation = !isEnabled
                guard listeningHistoryRequireConfirmationEnabled != requireConfirmation else { return }
                withAnimation(.easeInOut(duration: 0.25)) {
                    listeningHistoryRequireConfirmationEnabled = requireConfirmation
                }
                Task {
                    if isEnabled { isScanningListeningHistory = true }
                    defer { if isEnabled { isScanningListeningHistory = false } }
                    await AppModel.shared.handleListeningHistoryRequireConfirmationChanged(isEnabled: requireConfirmation)
                }
            }
        )
    }

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                HStack(spacing: 0) {
                    NavigationView {
                        mainContent
                    }
                    .navigationViewStyle(.stack)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Divider()

                    settingsTabContent
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                // TabView keeps both tabs alive so the engine continues running in the background.
                TabView(selection: $selectedTab) {
                    NavigationView {
                        mainContent
                    }
                    .navigationViewStyle(.stack)
                    .tabItem { Label("Home", systemImage: UIImage(systemName: "music.note.arrow.trianglehead.clockwise") != nil ? "music.note.arrow.trianglehead.clockwise" : "music.note") }
                    .tag(Tab.home)

                    settingsTabContent
                        .tabItem { Label("Settings", systemImage: "gear") }
                        .tag(Tab.settings)
                }
            }
        }
        .onValueChange(of: horizontalSizeClass) { newSizeClass in
            if newSizeClass == .compact {
                selectedTab = .settings
            }
        }
        .onAppear {
            refreshScrobbleLogDisplay(now: .now, forceReload: true)
            refreshMediaLibraryStatusIfNeeded()
            presentSetupIfNeeded()
            presentWhatsNewIfNeeded()
            handlePendingListeningHistoryLaunchRequestIfNeeded()
        }
        .onValueChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            refreshScrobbleLogDisplay(now: .now, forceReload: true)
            refreshMediaLibraryStatusIfNeeded()
            presentSetupIfNeeded()
            presentWhatsNewIfNeeded()
            if hasSeenSetup {
                AppModel.shared.startIfNeeded()
            }
            handlePendingListeningHistoryLaunchRequestIfNeeded()
        }
        .onValueChange(of: observer.authorizationStatus) { _ in
            refreshMediaLibraryStatusIfNeeded()
            presentSetupIfNeeded()
            handlePendingListeningHistoryLaunchRequestIfNeeded()
        }
        .onValueChange(of: auth.sessionKey) { _ in
            presentSetupIfNeeded()
            handlePendingListeningHistoryLaunchRequestIfNeeded()
        }
        .onValueChange(of: listenBrainzAuth.userToken) { _ in
            presentSetupIfNeeded()
            handlePendingListeningHistoryLaunchRequestIfNeeded()
        }
        .onValueChange(of: hasSeenSetup) { hasSeenSetup in
            guard hasSeenSetup else { return }
            presentWhatsNewIfNeeded()
            handlePendingListeningHistoryLaunchRequestIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: .openManualScrobble)) { _ in
            isShowingManualScrobble = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .openHelp)) { _ in
            selectedTab = .settings
        }
        .onReceive(NotificationCenter.default.publisher(for: .triggerPendingScan)) { _ in
            handlePendingListeningHistoryLaunchRequestIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: .triggerScrobbleSong)) { _ in
            Task {
                await engine.scrobbleNow(force: true)
            }
        }
        .fullScreenCover(isPresented: $isShowingSetup) {
            SetupHelpView(mode: .setup) {
                guard MPMediaLibrary.authorizationStatus() == .authorized else { return }
                guard auth.sessionKey != nil || listenBrainzAuth.isConnected else { return }
                hasSeenSetup = true
                isShowingSetup = false
                presentWhatsNewIfNeeded()
                AppModel.shared.startIfNeeded()
                handlePendingListeningHistoryLaunchRequestIfNeeded()
            }
        }
        .fullScreenCover(isPresented: $isShowingWhatsNew) {
            WhatsNewView {
                dismissWhatsNew()
            }
        }
#if os(iOS)
        .fullScreenCover(isPresented: $isShowingFullscreenNowPlaying) {
            FullscreenNowPlayingView(
                auth: auth,
                observer: observer,
                engine: engine,
                openURL: openURL
            )
            .presentationBackground(.clear)
        }
#endif
        // Custom Binding because .sheet(item:) would require URL: Identifiable.
        .sheet(isPresented: Binding(
            get: { inAppBrowserURL != nil },
            set: { isPresented in
                if !isPresented {
                    inAppBrowserURL = nil
                }
            }
        )) {
            if let url = inAppBrowserURL {
                InAppSafariView(url: url)
                    .ignoresSafeArea()
            }
        }
        .sheet(isPresented: $isShowingListeningHistoryReview) {
            ListeningHistoryReviewView {
                scrobbleLog.reload()
                lastScrobbleLogRefreshDate = .now
                engine.start()
            }
            .environmentObject(auth)
            .environmentObject(scrobbleLog)
        }
        .alert("Listening History", isPresented: Binding(
            get: { listeningHistoryAlertMessage != nil },
            set: { isPresented in
                if !isPresented {
                    listeningHistoryAlertMessage = nil
                }
            }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(listeningHistoryAlertMessage ?? "")
        }
        .preferredColorScheme(selectedAppTheme.preferredColorScheme)
    }

    var selectedAppTheme: AppTheme {
        AppTheme(rawValue: themeSelectionRawValue) ?? .system
    }

    var selectedButtonTheme: ButtonTheme {
        ButtonTheme(rawValue: buttonThemeSelectionRawValue) ?? .colorful
    }

    var selectedScanButtonLocation: ScanButtonLocation {
        ScanButtonLocation(rawValue: scanButtonLocationRawValue) ?? .recentScrobbles
    }

    var usesMonochromeButtons: Bool {
        selectedButtonTheme == .monochrome
    }

    var usesRedButtons: Bool {
        selectedButtonTheme == .red
    }

    func actionButtonForeground(_ defaultColor: Color) -> Color {
        if usesMonochromeButtons {
            return ActionButtonPalette.monochromeForeground
        }
        if usesRedButtons {
            return ActionButtonPalette.redForeground
        }
        return defaultColor
    }

    func actionButtonTint(_ defaultColor: Color) -> Color {
        if usesMonochromeButtons {
            return ActionButtonPalette.monochromeFill
        }
        if usesRedButtons {
            return ActionButtonPalette.red
        }
        return defaultColor
    }

    func actionButtonFill(_ defaultColor: Color, disabled: Bool = false) -> Color {
        if usesMonochromeButtons {
            return disabled ? ActionButtonPalette.monochromeDisabledFill : ActionButtonPalette.monochromeFill
        }
        if usesRedButtons {
            return disabled ? ActionButtonPalette.redDisabledFill : ActionButtonPalette.redFill
        }
        return defaultColor
    }

    func actionButtonBorder(_ defaultColor: Color, disabled: Bool = false) -> Color {
        if usesMonochromeButtons {
            return ActionButtonPalette.monochromeForeground.opacity(disabled ? 0.35 : 0.85)
        }
        if usesRedButtons {
            return disabled ? ActionButtonPalette.redBorder.opacity(0.35) : ActionButtonPalette.redBorder
        }
        return disabled ? .secondary.opacity(0.35) : defaultColor
    }

    var mainContent: some View {
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                controls
                trackCard
                statusCard
                scrobbleLogCard
                if let errorText {
                    Text(errorText)
                        .foregroundColor(Color.accentColor)
                        .font(.footnote)
                }
            }
            .padding()
            .padding(.top, 16)
            .animation(.easeInOut(duration: 0.3), value: observer.track)
            .animation(.easeInOut(duration: 0.3), value: auth.sessionKey != nil)
            .animation(.easeInOut(duration: 0.3), value: listenBrainzAuth.isConnected)
            .animation(.easeInOut(duration: 0.3), value: engine.statusText)
        }
        .refreshable {
            await refreshHome()
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            refreshScrobbleLogDisplay(now: .now)
        }
        .navigationTitle("")
    }

    var settingsTabContent: some View {
        SettingsView(isShowingSetup: $isShowingSetup, scrollRequest: $settingsScrollRequest)
            .environment(\.isEmbeddedInTab, true)
    }

    var contentCardBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(.regularMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(ActionButtonPalette.cardBackgroundOverlay)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(ActionButtonPalette.cardBorder, lineWidth: 1)
            }
    }


    func connectTapped() async {
        errorText = nil
        do {
            try await auth.connect()
            engine.start()
        } catch {
            if error is CancellationError { return }
            errorText = error.localizedDescription
        }
    }

    @MainActor
    func refreshHome() async {
        if listeningHistoryRequireConfirmationEnabled {
            await runListeningHistoryScanFromHome(showsResultAlert: false)
            return
        }

        let result = await AppModel.shared.runUserInitiatedListeningHistoryScan(bypassRecentTrackCooldown: true)
        if result.totalFlushedCount > 0 {
            scrobbleLog.reload()
            lastScrobbleLogRefreshDate = .now
        }
    }

    var canRunListeningHistoryScan: Bool {
        auth.sessionKey != nil || listenBrainzAuth.isConnected
    }

    @MainActor
    func runListeningHistoryScanFromHome(showsResultAlert: Bool) async {
        guard canRunListeningHistoryScan else { return }
        guard !isScanningListeningHistory else { return }
        isScanningListeningHistory = true
        defer { isScanningListeningHistory = false }

        let result = await AppModel.shared.runUserInitiatedListeningHistoryScan(
            allowExtendedLookback: true,
            allowSubmissionWhilePaused: true,
            bypassRecentTrackCooldown: true
        )

        if result.requiresConfirmation {
            if result.pendingReviewCount > 0 {
                isShowingListeningHistoryReview = true
            } else if showsResultAlert {
                listeningHistoryAlertMessage = listeningHistoryScanMessage(for: result)
            }
            return
        }

        if result.totalFlushedCount > 0 {
            scrobbleLog.reload()
            lastScrobbleLogRefreshDate = .now
        }

        if showsResultAlert {
            listeningHistoryAlertMessage = listeningHistoryScanMessage(for: result)
        }
    }

    func refreshScrobbleLogDisplay(now: Date, forceReload: Bool = false) {
        guard forceReload || now.timeIntervalSince(lastScrobbleLogRefreshDate) >= 60 else { return }
        scrobbleLog.reload()
        lastScrobbleLogRefreshDate = now
    }


    func presentSetupIfNeeded() {
        // Re-check on every scene activation — permissions can change while the app is backgrounded.
        let mediaAuthorized = (MPMediaLibrary.authorizationStatus() == .authorized)
        let hasAnyAccount = (auth.sessionKey != nil || listenBrainzAuth.isConnected)
        let shouldShow = (!hasSeenSetup || !mediaAuthorized || !hasAnyAccount)
        guard shouldShow else { return }

        if !isShowingSetup {
            isShowingSetup = true
        }
    }

    func refreshMediaLibraryStatusIfNeeded() {}

    func presentWhatsNewIfNeeded() {
        guard hasSeenSetup else { return }
        guard !isShowingSetup && !isShowingWhatsNew else { return }
        guard inAppBrowserURL == nil else { return }
        if WhatsNewRelease.shouldPresent() {
            isShowingWhatsNew = true
        }
    }

    func dismissWhatsNew() {
        WhatsNewRelease.markSeen()
        isShowingWhatsNew = false
        handlePendingListeningHistoryLaunchRequestIfNeeded()
    }

    func handlePendingManualScrobbleLaunchRequestIfNeeded() {
        guard hasSeenSetup else { return }
        guard !isShowingSetup && !isShowingWhatsNew else { return }
        guard AppSettings.consumePendingManualScrobbleLaunchRequest() else { return }
        isShowingManualScrobble = true
    }

    func handlePendingHelpLaunchRequestIfNeeded() {
        guard !isShowingSetup && !isShowingWhatsNew else { return }
        guard AppSettings.consumePendingHelpLaunchRequest() else { return }
        selectedTab = .settings
        NotificationCenter.default.post(name: .openHelp, object: nil)
    }

    func handlePendingListeningHistoryLaunchRequestIfNeeded() {
        handlePendingManualScrobbleLaunchRequestIfNeeded()
        handlePendingHelpLaunchRequestIfNeeded()
        guard hasSeenSetup else { return }
        guard !isShowingSetup && !isShowingWhatsNew else { return }
        guard inAppBrowserURL == nil else { return }
        guard !isHandlingPendingListeningHistoryLaunchRequest else { return }
        guard let request = AppSettings.consumePendingListeningHistoryLaunchRequest() else { return }

        isHandlingPendingListeningHistoryLaunchRequest = true
        selectedTab = .home
        listeningHistoryAlertMessage = nil
        Task { @MainActor in
            defer { isHandlingPendingListeningHistoryLaunchRequest = false }

            guard request != .openReviewOnly else {
                isShowingListeningHistoryReview = true
                return
            }

            guard canRunListeningHistoryScan else {
                if request == .scanAndOpenReview {
                    isShowingListeningHistoryReview = true
                }
                return
            }

            let result = await AppModel.shared.runUserInitiatedListeningHistoryScan(
                allowExtendedLookback: true,
                allowSubmissionWhilePaused: true,
                bypassRecentTrackCooldown: true
            )

            if result.totalFlushedCount > 0 {
                scrobbleLog.reload()
                lastScrobbleLogRefreshDate = .now
            }

            switch request {
            case .openReviewOnly:
                isShowingListeningHistoryReview = true
            case .scanAndOpenReview:
                isShowingListeningHistoryReview = true
            case .scanAndShowResult:
                isShowingListeningHistoryReview = false
                listeningHistoryAlertMessage = listeningHistoryScanMessage(for: result)
            }
        }
    }
}

func listeningHistoryScanMessage(for result: ListeningHistoryScanService.Result) -> String {
    if result.requiresConfirmation {
        if result.totalQueuedCount > 0 || result.skippedDuplicateCount > 0 {
            return String.localizedStringWithFormat(
                NSLocalizedString("Found %lld new library play(s) and %lld new Apple Music recent track(s).\nAdded %lld item(s) to the review list.\nSkipped %lld already imported play(s).", comment: ""),
                Int64(result.importedCount),
                Int64(result.importedRecentTrackCount),
                Int64(result.totalQueuedCount),
                Int64(result.skippedDuplicateCount)
            )
        } else if result.recentTracksAuthorizationUnavailable {
            return NSLocalizedString(
                "No new library plays found. Apple Music recent tracks could not be checked because Music access is disabled.",
                comment: ""
            )
        } else if result.recentTracksStatus == .seeded {
            return NSLocalizedString(
                "Apple Music recent tracks were initialized from your current history. Future scans will only add newer plays to the review list.",
                comment: ""
            )
        } else if result.recentTracksStatus == .fetchFailed {
            return NSLocalizedString(
                "No new library plays found. Apple Music recent tracks could not be checked because the Apple Music API request failed.",
                comment: ""
            )
        } else {
            return NSLocalizedString(
                "No new plays found. Scrobbling from Listening History only works for songs added to your Library.",
                comment: ""
            )
        }
    }

    if result.totalImportedCount > 0 || result.totalFlushedCount > 0 || result.skippedDuplicateCount > 0 {
        return String.localizedStringWithFormat(
            NSLocalizedString("Found %lld new library play(s) and %lld new Apple Music recent track(s).\nSubmitted %lld scrobble(s).\nSkipped %lld already imported play(s).", comment: ""),
            Int64(result.importedCount),
            Int64(result.importedRecentTrackCount),
            Int64(result.totalFlushedCount),
            Int64(result.skippedDuplicateCount)
        )
    } else if result.recentTracksAuthorizationUnavailable {
        return NSLocalizedString(
            "No new library plays found. Apple Music recent tracks could not be checked because Music access is disabled.",
            comment: ""
        )
    } else if result.recentTracksStatus == .seeded {
        return NSLocalizedString(
            "Apple Music recent tracks were initialized from your current history. Future scans will only import newer plays.",
            comment: ""
        )
    } else if result.recentTracksStatus == .fetchFailed {
        return NSLocalizedString(
            "No new library plays found. Apple Music recent tracks could not be checked because the Apple Music API request failed.",
            comment: ""
        )
    } else {
        return NSLocalizedString(
            "No new plays found. Scrobbling from Listening History only works for songs added to your Library.",
            comment: ""
        )
    }
}
