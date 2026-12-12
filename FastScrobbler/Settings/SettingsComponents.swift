import SwiftUI

let proYellow = Color(red: 0.89, green: 0.71, blue: 0.16)
let darkOrange = Color(red: 0.85, green: 0.40, blue: 0.0)
let scrobbleNowPurple = Color(UIColor { traitCollection in
    traitCollection.userInterfaceStyle == .dark
        ? UIColor(red: 0.66, green: 0.36, blue: 0.78, alpha: 1.0)
        : UIColor(red: 0.58, green: 0.28, blue: 0.72, alpha: 1.0)
})

struct SettingsIconBadge: View {
    let systemImage: String
    let backgroundColor: Color
    var foregroundColor: Color = .white
    var iconSize: CGFloat = 13
    var yOffset: CGFloat = 0

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(backgroundColor)
                .frame(width: 28, height: 28)
            Image(systemName: systemImage)
                .font(.system(size: iconSize, weight: .medium))
                .foregroundColor(foregroundColor)
                .offset(y: yOffset)
        }
    }
}

struct SettingsBrandIconBadge: View {
    let imageName: String
    let backgroundColor: Color
    var foregroundColor: Color = .white
    var iconSize: CGFloat = 13

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(backgroundColor)
                .frame(width: 28, height: 28)
            Image(imageName)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .foregroundColor(foregroundColor)
        }
    }
}

struct ProFeatureBadge: View {
    var body: some View {
        Text("Pro")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(proYellow)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .accessibilityLabel("Pro")
    }
}

enum SettingsScrollTarget: String {
    case listeningHistory

    var anchorID: String {
        rawValue
    }
}

struct SettingsScrollRequest: Equatable {
    let target: SettingsScrollTarget
    let token = UUID()
}

enum SettingsActiveAlert: Identifiable {
    case logoutConfirmation
    case listenBrainzLogoutConfirmation
    case resetConfirmation
    case listeningHistoryScanResult(message: String)

    var id: String {
        switch self {
        case .logoutConfirmation:
            return "logoutConfirmation"
        case .listenBrainzLogoutConfirmation:
            return "listenBrainzLogoutConfirmation"
        case .resetConfirmation:
            return "resetConfirmation"
        case .listeningHistoryScanResult(let message):
            return "listeningHistoryScanResult-\(message)"
        }
    }
}

enum SettingsRoute: Hashable {
    case scrobbleControls
    case listeningHistory
    case theme
    case liveActivity
    case account
    case about
    case advanced

    case appStorage
    case icloudSync
    case appleMusicAPI
    case debug
    case help
    case removeBracketsFromSongTitles
    case removeBracketsFromAlbumTitles
    case textReplacement
    case firstArtistOnly
    case proUpgrade
    case scanButtonLocation
}
