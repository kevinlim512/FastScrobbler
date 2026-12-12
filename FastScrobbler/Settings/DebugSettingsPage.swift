import SwiftUI

struct DebugSettingsPage: View {
    let isShowingSetup: Binding<Bool>?
    @ObservedObject private var screenshotMode = ScreenshotModeManager.shared

    var body: some View {
        Form {
            Section {
                if let isShowingSetup {
                    Button("Show Setup") {
                        isShowingSetup.wrappedValue = true
                    }
                }

                Button {
                    fatalError("Crashlytics test crash")
                }
                label: {
                    Text("Test Crashlytics")
                        .foregroundStyle(Color.accentColor)
                }

                Toggle("Screenshot Mode", isOn: $screenshotMode.isEnabled)
            }
        }
        .navigationTitle("Debug")
        .navigationBarTitleDisplayMode(.inline)
    }
}
