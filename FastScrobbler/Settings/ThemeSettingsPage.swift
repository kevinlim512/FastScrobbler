import SwiftUI

struct ThemeSettingsPage: View {
    @AppStorage(AppSettings.Keys.themeSelection) private var themeSelectionRawValue = AppTheme.system.rawValue
    @AppStorage(AppSettings.Keys.buttonThemeSelection) private var buttonThemeSelectionRawValue = ButtonTheme.colorful.rawValue

    var body: some View {
        Form {
            Section {
                Picker("App Theme", selection: $themeSelectionRawValue) {
                    Text("System").tag(AppTheme.system.rawValue)
                    Text("Light").tag(AppTheme.light.rawValue)
                    Text("Dark").tag(AppTheme.dark.rawValue)
                }

                Picker("Button Theme", selection: $buttonThemeSelectionRawValue) {
                    Text("Colourful").tag(ButtonTheme.colorful.rawValue)
                    Text("Red").tag(ButtonTheme.red.rawValue)
                    Text("Greyscale").tag(ButtonTheme.monochrome.rawValue)
                }
            }
        }
        .navigationTitle("Theme")
        .navigationBarTitleDisplayMode(.inline)
    }
}
