import SwiftUI

struct ScanButtonLocationSettingsPage: View {
    @AppStorage(AppSettings.Keys.scanButtonLocation) private var scanButtonLocationRawValue = ScanButtonLocation.recentScrobbles.rawValue

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    var body: some View {
        Form {
            Section {
                ForEach(ScanButtonLocation.allCases) { location in
                    Button {
                        scanButtonLocationRawValue = location.rawValue
                    } label: {
                        HStack {
                            Text(location.localizedName)
                                .foregroundStyle(.primary)
                            Spacer()
                            if scanButtonLocationRawValue == location.rawValue {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            } footer: {
                Text(localized("Choose where to display the \"Scan Listening History\" shortcut button, or disable it."))
            }
        }
        .navigationTitle(localized("Scan History Shortcut"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
