import ServiceManagement
import SwiftUI

enum CardPalette {
    static let backgroundOverlay = dynamicColor(
        light: NSColor(white: 1.0, alpha: 0.96),
        dark: NSColor(white: 0.10, alpha: 0.86)
    )
    static let border = dynamicColor(
        light: NSColor(white: 0.0, alpha: 0.10),
        dark: NSColor(white: 1.0, alpha: 0.16)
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

enum PagePalette {
    static let background = dynamicColor(
        light: NSColor(white: 0.97, alpha: 1.0),
        dark: NSColor(white: 0.14, alpha: 1.0)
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

let macSettingsButtonMinHeight: CGFloat = 28
let macLinksSectionRed = Color(red: 0.72, green: 0.14, blue: 0.14)

struct MacContentCardBackground: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(.regularMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(CardPalette.backgroundOverlay)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(CardPalette.border, lineWidth: 1)
            }
    }
}

enum MacStartAtLoginManager {
    static var status: SMAppService.Status {
        SMAppService.mainApp.status
    }

    // .requiresApproval counts as "enabled" because the user already toggled it on;
    // macOS just hasn't granted final permission yet.
    static var isEnabled: Bool {
        switch status {
        case .enabled, .requiresApproval:
            return true
        default:
            return false
        }
    }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}

struct ProFeatureBadge: View {
    var body: some View {
        EmptyView()
    }
}

enum SettingsRoute: Hashable {
    case removeBracketsFromSongTitles
    case removeBracketsFromAlbumTitles
    case textReplacement
    case firstArtistOnly
}
