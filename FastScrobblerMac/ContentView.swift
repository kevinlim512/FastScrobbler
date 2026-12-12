#if canImport(MediaPlayer)
import MediaPlayer
#endif
import SwiftUI

struct ContentView: View {
    private enum Keys {
        static let hasSeenSetup = "FastScrobbler.Setup.hasSeen"
    }

    enum Layout {
        static let sectionSpacing: CGFloat = 12
        static let cardPadding: CGFloat = 14
        static let contentPadding: CGFloat = MacFloatingBarLayout.contentHorizontalPadding
        static let controlsSpacing: CGFloat = 10
        static let controlsTopPadding: CGFloat = 4
        static let statusLineSpacing: CGFloat = 5
        static let trackCardSpacing: CGFloat = 8
        static let nowPlayingLineSpacing: CGFloat = 4
        static let progressTopPadding: CGFloat = 8
        static let logRowSpacing: CGFloat = 8
    }

    enum ActionButtonPalette {
        static let cardBackgroundOverlay = dynamicColor(
            light: NSColor(white: 1.0, alpha: 0.96),
            dark: NSColor(white: 0.10, alpha: 0.86)
        )
        static let cardBorder = dynamicColor(
            light: NSColor(white: 0.0, alpha: 0.10),
            dark: NSColor(white: 1.0, alpha: 0.16)
        )
        static let resume = dynamicColor(
            light: NSColor(red: 0.22, green: 0.88, blue: 0.42, alpha: 1.0),
            dark: NSColor(red: 0.34, green: 0.96, blue: 0.53, alpha: 1.0)
        )
        static let resumeForeground = dynamicColor(
            light: NSColor(red: 0.10, green: 0.44, blue: 0.21, alpha: 1.0),
            dark: NSColor(red: 0.76, green: 0.95, blue: 0.81, alpha: 1.0)
        )
        static let resumeBorder = dynamicColor(
            light: NSColor(red: 0.00, green: 0.72, blue: 0.20, alpha: 1.0),
            dark: NSColor(red: 0.00, green: 0.84, blue: 0.31, alpha: 1.0)
        )
        static let resumeFill = dynamicColor(
            light: NSColor(red: 0.82, green: 0.94, blue: 0.85, alpha: 0.20),
            dark: NSColor(red: 0.16, green: 0.40, blue: 0.23, alpha: 0.30)
        )
        static let scrobbleNow = dynamicColor(
            light: NSColor(red: 0.73, green: 0.42, blue: 0.82, alpha: 1.0),
            dark: NSColor(red: 0.79, green: 0.52, blue: 0.86, alpha: 1.0)
        )
        static let scrobbleNowForeground = dynamicColor(
            light: NSColor(red: 0.42, green: 0.27, blue: 0.49, alpha: 1.0),
            dark: NSColor(red: 0.88, green: 0.82, blue: 0.93, alpha: 1.0)
        )
        static let scrobbleNowBorder = dynamicColor(
            light: NSColor(red: 0.58, green: 0.28, blue: 0.72, alpha: 1.0),
            dark: NSColor(red: 0.66, green: 0.36, blue: 0.78, alpha: 1.0)
        )
        static let scrobbleNowFill = dynamicColor(
            light: NSColor(red: 0.90, green: 0.84, blue: 0.94, alpha: 0.18),
            dark: NSColor(red: 0.38, green: 0.28, blue: 0.48, alpha: 0.28)
        )
        static let account = dynamicColor(
            light: NSColor(red: 0.34, green: 0.62, blue: 0.86, alpha: 1.0),
            dark: NSColor(red: 0.42, green: 0.70, blue: 0.90, alpha: 1.0)
        )
        static let accountForeground = dynamicColor(
            light: NSColor(red: 0.21, green: 0.34, blue: 0.50, alpha: 1.0),
            dark: NSColor(red: 0.80, green: 0.89, blue: 0.96, alpha: 1.0)
        )
        static let monochromeForeground = dynamicColor(
            light: NSColor(white: 0.0, alpha: 1.0),
            dark: NSColor(white: 1.0, alpha: 1.0)
        )
        static let monochromeFill = dynamicColor(
            light: NSColor(white: 0.62, alpha: 1.0),
            dark: NSColor(white: 0.52, alpha: 1.0)
        )
        static let monochromeDisabledFill = dynamicColor(
            light: NSColor(white: 0.72, alpha: 1.0),
            dark: NSColor(white: 0.42, alpha: 1.0)
        )
        static let red = dynamicColor(
            light: NSColor(red: 0.88, green: 0.26, blue: 0.28, alpha: 1.0),
            dark: NSColor(red: 0.94, green: 0.38, blue: 0.40, alpha: 1.0)
        )
        static let redForeground = dynamicColor(
            light: NSColor(red: 0.54, green: 0.16, blue: 0.18, alpha: 1.0),
            dark: NSColor(red: 0.96, green: 0.82, blue: 0.84, alpha: 1.0)
        )
        static let redBorder = dynamicColor(
            light: NSColor(red: 0.78, green: 0.24, blue: 0.26, alpha: 1.0),
            dark: NSColor(red: 0.86, green: 0.34, blue: 0.36, alpha: 1.0)
        )
        static let redFill = dynamicColor(
            light: NSColor(red: 0.95, green: 0.82, blue: 0.84, alpha: 0.20),
            dark: NSColor(red: 0.56, green: 0.24, blue: 0.26, alpha: 0.30)
        )
        static let redDisabledFill = dynamicColor(
            light: NSColor(red: 0.95, green: 0.82, blue: 0.84, alpha: 0.10),
            dark: NSColor(red: 0.56, green: 0.24, blue: 0.26, alpha: 0.15)
        )
        static let accountBorder = dynamicColor(
            light: NSColor(red: 0.24, green: 0.48, blue: 0.72, alpha: 1.0),
            dark: NSColor(red: 0.30, green: 0.56, blue: 0.78, alpha: 1.0)
        )
        static let accountFill = dynamicColor(
            light: NSColor(red: 0.84, green: 0.90, blue: 0.96, alpha: 0.18),
            dark: NSColor(red: 0.22, green: 0.34, blue: 0.48, alpha: 0.28)
        )
        static let manualForeground = dynamicColor(
            light: NSColor(white: 0.08, alpha: 1.0),
            dark: NSColor(white: 0.92, alpha: 1.0)
        )
        static let manualFill = dynamicColor(
            light: NSColor(white: 1.0, alpha: 0.60),
            dark: NSColor(white: 0.16, alpha: 0.70)
        )
        static let disabledFill = dynamicColor(
            light: NSColor(white: 1.0, alpha: 0.52),
            dark: NSColor(white: 0.20, alpha: 0.64)
        )

        private static func dynamicColor(light: NSColor, dark: NSColor) -> Color {
            Color(
                NSColor(name: nil) { appearance in
                    let bestMatch = appearance.bestMatch(from: [.aqua, .darkAqua])
                    return bestMatch == .darkAqua ? dark : light
                }
            )
        }
    }

    @EnvironmentObject var auth: LastFMAuthManager
    @EnvironmentObject var listenBrainzAuth: ListenBrainzAuthManager
    @EnvironmentObject var observer: AppleMusicNowPlayingObserver
    @EnvironmentObject var engine: ScrobbleEngine
    @EnvironmentObject var scrobbleLog: ScrobbleLogStore
    @EnvironmentObject var permissions: PermissionStatusStore
    @EnvironmentObject var pro: ProPurchaseManager

    @Environment(\.openURL) var openURL
    @Environment(\.scenePhase) var scenePhase

    @AppStorage(Keys.hasSeenSetup) var hasSeenSetup = false
    @AppStorage(AppSettings.Keys.buttonThemeSelection) var buttonThemeSelectionRawValue = ButtonTheme.colorful.rawValue

    @State var lastScrobbleLogRefreshDate: Date = .distantPast
    @State var errorText: String?
    enum ListenBrainzConnectReturnTarget {
        case setup
        case help
        case settings
    }

    @State var isShowingSetup = false
    @State var isShowingWhatsNew = false
    @State var isShowingHelp = false
    @State var isShowingSettings = false
    @State var isShowingManualScrobble = false
    @State var isShowingListenBrainzConnect = false
    @State var listenBrainzConnectReturnTarget: ListenBrainzConnectReturnTarget = .settings

    var body: some View {
        Group {
            // NavigationStack avoids the two-column split layout NavigationView produces on macOS.
            NavigationStack {
                mainContent
            }
        }
        // scenePhase doesn't fire reliably for popover-style menu bar apps, so we refresh
        // permissions each time the popover is about to become visible instead.
        .onReceive(NotificationCenter.default.publisher(for: .fastScrobblerPopoverWillShow)) { _ in
            refreshScrobbleLogDisplay(now: .now, forceReload: true)
            refreshPermissionStatusesIfNeeded()
        }
        .onAppear {
            refreshScrobbleLogDisplay(now: .now, forceReload: true)
            refreshPermissionStatusesIfNeeded()
            presentWhatsNewIfNeeded()
        }
        .onValueChange(of: scenePhase) { phase in
            guard phase == .active else { return }
            refreshScrobbleLogDisplay(now: .now, forceReload: true)
            refreshPermissionStatusesIfNeeded()
            presentWhatsNewIfNeeded()
        }
        .onValueChange(of: observer.authorizationStatus) { _ in
            refreshPermissionStatusesIfNeeded()
        }
        .onValueChange(of: auth.sessionKey) { _ in
            presentSetupIfNeeded()
        }
        .onValueChange(of: listenBrainzAuth.isConnected) { _ in
            presentSetupIfNeeded()
        }
        .onValueChange(of: hasSeenSetup) { hasSeenSetup in
            guard hasSeenSetup else { return }
            presentWhatsNewIfNeeded()
        }
        .overlay {
            macModalOverlay
        }
    }

    var mainContent: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(alignment: .leading, spacing: Layout.sectionSpacing) {
                    macAttentionBanner
                    controls
                    trackCard
                    statusCard
                    scrobbleLogCard
                    if let errorText {
                        Text(errorText)
                            .foregroundColor(.red)
                            .font(.footnote)
                    }
                }
                .padding(Layout.contentPadding)
                .padding(.top, -8)
                .padding(.top, MacFloatingBarLayout.contentTopPadding) // room for the floating top buttons
                .animation(.easeInOut(duration: 0.3), value: observer.track)
                .animation(.easeInOut(duration: 0.3), value: auth.sessionKey != nil)
                .animation(.easeInOut(duration: 0.3), value: listenBrainzAuth.isConnected)
                .animation(.easeInOut(duration: 0.3), value: engine.statusText)
            }

            macPopoverTopButtons
                .padding(.top, MacFloatingBarLayout.topButtonsTopInset)
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            refreshScrobbleLogDisplay(now: .now)
        }
        .navigationTitle("")
        .toolbar {}
    }

    var macPopoverTopButtons: some View {
        HStack(spacing: 10) {
            MacCapsuleControlButton(
                title: "Help",
                systemImage: "questionmark.circle",
                help: "Help",
                accessibilityLabel: "Help"
            ) {
                isShowingHelp = true
            }

            MacCapsuleControlButton(
                title: "Settings",
                systemImage: "gear",
                help: "Settings",
                accessibilityLabel: "Settings"
            ) {
                isShowingSettings = true
            }
        }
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

    var selectedButtonTheme: ButtonTheme {
        ButtonTheme(rawValue: buttonThemeSelectionRawValue) ?? .colorful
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
        return defaultColor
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

    var musicControlActionTitle: String {
        switch permissions.automationStatus {
        case .notDetermined:
            return NSLocalizedString("Allow Music Control", comment: "")
        case .denied, .restricted, .authorized:
            return NSLocalizedString("Open System Settings", comment: "")
        }
    }

    func handleMusicControlPermissionAction() {
        switch permissions.automationStatus {
        case .notDetermined:
            Task { @MainActor in
                await observer.requestMusicControlPermission()
                await permissions.refreshNow(observer: observer)
                AppModel.shared.startIfNeeded()
            }
        case .denied, .restricted, .authorized:
            if let automationSettingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
                openURL(automationSettingsURL)
            } else if let privacySettingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
                openURL(privacySettingsURL)
            }
        }
    }

    func refreshScrobbleLogDisplay(now: Date, forceReload: Bool = false) {
        guard forceReload || now.timeIntervalSince(lastScrobbleLogRefreshDate) >= 60 else { return }
        scrobbleLog.reload()
        lastScrobbleLogRefreshDate = now
    }


    func presentSetupIfNeeded() {
        let hasAnyAccount = auth.sessionKey != nil || listenBrainzAuth.isConnected
        let shouldShow = (!hasSeenSetup || !hasAnyAccount || permissions.automationStatus != .authorized)
        guard shouldShow else { return }

        isShowingHelp = false
        if !isShowingSetup {
            isShowingSetup = true
        }
    }

    func refreshPermissionStatusesIfNeeded() {
        Task { @MainActor in
            await permissions.refreshNow(observer: observer)
            observer.refreshOnceIfAuthorized()
            presentSetupIfNeeded()

            let hasAnyAccount = auth.sessionKey != nil || listenBrainzAuth.isConnected
            if hasSeenSetup, hasAnyAccount, permissions.automationStatus == .authorized {
                AppModel.shared.startIfNeeded()
            }
        }
    }

    func presentWhatsNewIfNeeded() {}

    func dismissWhatsNew() {
        WhatsNewRelease.markSeen()
        isShowingWhatsNew = false
    }
}

