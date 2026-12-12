import ActivityKit
import SwiftUI

struct LiveActivitySettingsPage: View {
    @AppStorage(LiveActivityManager.enabledDefaultsKey) private var liveActivityEnabled = false
    @AppStorage(LiveActivityManager.compactModeDefaultsKey) private var liveActivityCompactModeEnabled = false

    var body: some View {
        Form {
            Section {
                Toggle("Show Live Activity", isOn: $liveActivityEnabled)
                    .onValueChange(of: liveActivityEnabled) { isEnabled in
                        if isEnabled {
                            Task { @MainActor in
                                await LiveActivityManager.shared.startIfPossible()
                            }
                        } else {
                            Task { @MainActor in
                                await LiveActivityManager.shared.stop()
                            }
                        }
                    }

                Picker("Live Activity Size", selection: $liveActivityCompactModeEnabled) {
                    Text("Default").tag(false)
                    Text("Compact").tag(true)
                }
                .disabled(!liveActivityEnabled)
                .allowsHitTesting(liveActivityEnabled)
                .opacity(liveActivityEnabled ? 1.0 : 0.5)
                .onValueChange(of: liveActivityCompactModeEnabled) { _ in
                    LiveActivityManager.shared.refreshActiveActivity()
                }

                if #available(iOS 16.1, *) {
                    if !ActivityAuthorizationInfo().areActivitiesEnabled {
                        Text("Live Activities are disabled in iOS Settings for FastScrobbler.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Text("Shows scrobbling status on your Lock Screen and Dynamic Island.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Live Activity")
        .navigationBarTitleDisplayMode(.inline)
    }
}
