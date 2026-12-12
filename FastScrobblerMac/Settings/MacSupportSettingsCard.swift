import SwiftUI

struct MacSupportSettingsCard: View {
    private static let repositoryURL = URL(string: "https://github.com/kevinlim512/FastScrobbler")!
    private static let redditURL = URL(string: "https://www.reddit.com/r/FastScrobbler/")!
    private static let redditSubmitURL = URL(string: "https://www.reddit.com/r/FastScrobbler/submit")!
    private static let writeReviewURL = URL(string: "https://apps.apple.com/app/id6759501541?action=write-review")!

    @Environment(\.openURL) private var openURL

    @Binding var isConfirmingReset: Bool
    let onResetSettings: () -> Void

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 12) {
                macRedditButton
                macAskQuestionButton
                macRateButton
                macGitHubButton
                macResetButton
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(MacContentCardBackground())
    }

    private var macRedditButton: some View {
        Button {
            openURL(Self.redditURL)
        } label: {
            settingsBrandLabel(title: "r/FastScrobbler", imageName: "reddit_logo", color: .white, iconSize: 16)
                .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
        }
        .buttonStyle(.borderedProminent)
        .pillButtonBorder()
        .tint(macLinksSectionRed)
    }

    private var macAskQuestionButton: some View {
        Button {
            openURL(Self.redditSubmitURL)
        } label: {
            Label("Ask a Question or Report a Bug", systemImage: "questionmark.bubble")
                .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
        }
        .buttonStyle(.borderedProminent)
        .pillButtonBorder()
        .tint(macLinksSectionRed)
    }

    private var macRateButton: some View {
        Button {
            openURL(Self.writeReviewURL)
        } label: {
            Label("Rate FastScrobbler", systemImage: "star.bubble")
                .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
        }
        .buttonStyle(.borderedProminent)
        .pillButtonBorder()
        .tint(macLinksSectionRed)
    }

    private var macGitHubButton: some View {
        Button {
            openURL(Self.repositoryURL)
        } label: {
            settingsBrandLabel(title: "GitHub", imageName: "github_logo", color: .white, iconSize: 16)
                .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
        }
        .buttonStyle(.borderedProminent)
        .pillButtonBorder()
        .tint(macLinksSectionRed)
    }

    private var macResetButton: some View {
        Group {
            if isConfirmingReset {
                HStack(spacing: 8) {
                    Text(localized("Reset Settings?"))
                        .foregroundStyle(.secondary)
                        .font(.headline)
                    Spacer()
                    Button(localized("Cancel")) {
                        isConfirmingReset = false
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    Button(localized("Reset")) {
                        isConfirmingReset = false
                        onResetSettings()
                    }
                    .buttonStyle(.borderedProminent)
                    .pillButtonBorder()
                    .tint(.red)
                }
                .frame(minHeight: macSettingsButtonMinHeight)
            } else {
                Button {
                    isConfirmingReset = true
                } label: {
                    Label("Reset Settings", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
                }
                .buttonStyle(.bordered)
                .pillButtonBorder()
                .tint(.red)
            }
        }
    }

    private func settingsBrandLabel(title: LocalizedStringKey, imageName: String, color: Color, iconSize: CGFloat = 24) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(imageName)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .frame(width: iconSize + 5, alignment: .center)
        }
        .foregroundStyle(color)
    }
}
