import SwiftUI

struct MacGeneralSettingsCard: View {
    @AppStorage(AppSettings.Keys.buttonThemeSelection) private var buttonThemeSelectionRawValue = ButtonTheme.colorful.rawValue
    @EnvironmentObject private var appLanguage: AppLanguageStore

    @Binding var startAtLoginEnabled: Bool
    @Binding var startAtLoginErrorText: String?

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    var body: some View {
        let requiresApproval = (MacStartAtLoginManager.status == .requiresApproval)
        VStack(alignment: .leading, spacing: 12) {
            Text(localized("General"))
                .font(.title3.weight(.semibold))

            HStack(alignment: .center, spacing: -20) {
                Text(localized("Language"))
                Picker(localized("Language"), selection: $appLanguage.selection) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.title).tag(language)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(width: 180)
            }
            .fixedSize()

            HStack(alignment: .center, spacing: -20) {
                Text(localized("Button Theme"))
                Picker(localized("Button Theme"), selection: $buttonThemeSelectionRawValue) {
                    Text(localized("Colourful")).tag(ButtonTheme.colorful.rawValue)
                    Text(localized("Red")).tag(ButtonTheme.red.rawValue)
                    Text(localized("Greyscale")).tag(ButtonTheme.monochrome.rawValue)
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(width: 180)
            }
            .fixedSize()

            Toggle(localized("Start at login"), isOn: $startAtLoginEnabled)
                .onValueChange(of: startAtLoginEnabled) { isEnabled in
                    Task { @MainActor in
                        do {
                            try MacStartAtLoginManager.setEnabled(isEnabled)
                        } catch {
                            startAtLoginErrorText = error.localizedDescription
                        }
                        startAtLoginEnabled = MacStartAtLoginManager.isEnabled
                    }
                }

            Text(
                requiresApproval
                    ? NSLocalizedString("Requires approval in System Settings → Login Items.", comment: "")
                    : NSLocalizedString("Launches FastScrobbler when you sign in.", comment: "")
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(MacContentCardBackground())
        .alert(localized("Couldn't update Start at login"), isPresented: Binding(
            get: { startAtLoginErrorText != nil },
            set: { isPresented in
                if !isPresented {
                    startAtLoginErrorText = nil
                }
            }
        )) {
            Button(localized("OK"), role: .cancel) {}
        } message: {
            Text(startAtLoginErrorText ?? "")
        }
    }
}
