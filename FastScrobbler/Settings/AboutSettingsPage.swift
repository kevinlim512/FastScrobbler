import SwiftUI

struct AboutSettingsPage: View {
    private static let repositoryURL = URL(string: "https://github.com/kevinlim512/FastScrobbler")!
    private static let redditURL = URL(string: "https://www.reddit.com/r/FastScrobbler/")!
    private static let redditSubmitURL = URL(string: "https://www.reddit.com/r/FastScrobbler/submit")!
    private static let writeReviewURL = URL(string: "https://apps.apple.com/app/id6759501541?action=write-review")!
    private static let privacyPolicyURL = URL(string: "https://github.com/kevinlim512/FastScrobbler/blob/main/PRIVACY_POLICY.md")!

    @Environment(\.openURL) private var openURL
    @Binding var isShowingWhatsNew: Bool

    private var appVersionString: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "7.0"
        return String.localizedStringWithFormat(NSLocalizedString("Version %@", comment: ""), version)
    }

    var body: some View {
        Form {
            Section("Links") {
                Button {
                    openURL(Self.redditURL)
                } label: {
                    Label {
                        Text("r/FastScrobbler")
                            .fontWeight(.medium)
                    } icon: {
                        SettingsBrandIconBadge(imageName: "reddit_logo", backgroundColor: Color(red: 1.0, green: 0.27, blue: 0.0), iconSize: 18)
                    }
                }

                Button {
                    openURL(Self.redditSubmitURL)
                } label: {
                    Label {
                        Text("Ask a Question or Report a Bug")
                            .fontWeight(.medium)
                    } icon: {
                        SettingsIconBadge(systemImage: "questionmark.bubble.fill", backgroundColor: .blue)
                    }
                }

                Button {
                    openURL(Self.writeReviewURL)
                } label: {
                    Label {
                        Text("Rate FastScrobbler")
                            .fontWeight(.medium)
                    } icon: {
                        SettingsIconBadge(systemImage: "star.bubble.fill", backgroundColor: .orange)
                    }
                }

                Button {
                    openURL(Self.repositoryURL)
                } label: {
                    Label {
                        Text("GitHub")
                            .fontWeight(.medium)
                    } icon: {
                        SettingsBrandIconBadge(imageName: "github_logo", backgroundColor: Color(white: 0.2), iconSize: 18)
                    }
                }
            }

            Section("Legal") {
                Button {
                    openURL(Self.privacyPolicyURL)
                } label: {
                    Label {
                        Text("Privacy Policy")
                            .fontWeight(.medium)
                    } icon: {
                        Image(systemName: "lock.shield")
                    }
                    .foregroundStyle(Color.accentColor)
                }
            }

            Section {
                Button {
                    isShowingWhatsNew = true
                } label: {
                    HStack {
                        Label {
                            Text("What's New")
                        } icon: {
                            SettingsIconBadge(systemImage: "sparkles", backgroundColor: .purple)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
            } footer: {
                Text(appVersionString)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(.primary)
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}
