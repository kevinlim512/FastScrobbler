import SwiftUI

struct AdvancedSettingsPage: View {
    @Binding var activeAlert: SettingsActiveAlert?

    var body: some View {
        Form {
            Section {
                NavigationLink(value: SettingsRoute.icloudSync) {
                    Label {
                        Text("iCloud Sync")
                    } icon: {
                        SettingsIconBadge(systemImage: "icloud.fill", backgroundColor: .blue)
                    }
                }

                NavigationLink(value: SettingsRoute.appStorage) {
                    Label {
                        Text("App Storage")
                    } icon: {
                        SettingsIconBadge(systemImage: "externaldrive.fill", backgroundColor: .gray)
                    }
                }
            }

            Section {
                Button {
                    activeAlert = .resetConfirmation
                } label: {
                    Label {
                        Text("Reset Settings")
                            .fontWeight(.medium)
                    } icon: {
                        Image(systemName: "arrow.counterclockwise")
                    }
                    .foregroundStyle(Color.accentColor)
                }
            }
        }
        .navigationTitle("Advanced")
        .navigationBarTitleDisplayMode(.inline)
    }
}
