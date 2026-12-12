import SwiftUI

struct MacListenBrainzAccountCard: View {
    @EnvironmentObject private var listenBrainzAuth: ListenBrainzAuthManager
    @Environment(\.openURL) private var openURL

    @Binding var isConfirmingListenBrainzSignOut: Bool
    @Binding var isShowingListenBrainzConnectSheet: Bool
    let onOpenListenBrainzConnect: (() -> Void)?

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(localized("ListenBrainz Account"))
                    .font(.title3.weight(.semibold))
                Spacer()
                Text(listenBrainzAuth.isConnected ? NSLocalizedString("Signed in", comment: "") : NSLocalizedString("Not connected", comment: ""))
                    .foregroundStyle(listenBrainzAuth.isConnected ? .green : .secondary)
            }

            if listenBrainzAuth.isConnected {
                if let username = listenBrainzAuth.username {
                    HStack {
                        Text(localized("Username"))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(username)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                    .font(.subheadline)
                }

                HStack(spacing: 12) {
                    if !isConfirmingListenBrainzSignOut {
                        Button {
                            if let url = listenBrainzAuth.freshProfileURL() {
                                openURL(url)
                            }
                        } label: {
                            Label(localized("View Profile"), systemImage: "person.circle")
                                .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
                        }
                        .buttonStyle(.bordered)
                        .pillButtonBorder()
                        .disabled(listenBrainzAuth.profileURL == nil)
                    }

                    if isConfirmingListenBrainzSignOut {
                        HStack(spacing: 8) {
                            Text(localized("Sign Out?"))
                                .foregroundStyle(.secondary)
                                .font(.headline)
                            Spacer()
                            Button(localized("Cancel")) {
                                isConfirmingListenBrainzSignOut = false
                            }
                            .buttonStyle(.bordered)
                            .pillButtonBorder()
                            Button(localized("Sign Out")) {
                                isConfirmingListenBrainzSignOut = false
                                performListenBrainzLogout()
                            }
                            .buttonStyle(.borderedProminent)
                            .pillButtonBorder()
                            .tint(.red)
                        }
                        .frame(minHeight: macSettingsButtonMinHeight)
                    } else {
                        Button {
                            isConfirmingListenBrainzSignOut = true
                        } label: {
                            Label(localized("Sign Out"), systemImage: "power")
                                .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
                        }
                        .buttonStyle(.bordered)
                        .pillButtonBorder()
                        .tint(.red)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text(localized("Beta feature: Sign in to start scrobbling to your ListenBrainz account."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Button {
                        if let onOpenListenBrainzConnect {
                            onOpenListenBrainzConnect()
                        } else {
                            isShowingListenBrainzConnectSheet = true
                        }
                    } label: {
                        Label(localized("Sign In to ListenBrainz"), systemImage: "waveform.path.ecg")
                            .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
                    }
                    .buttonStyle(.borderedProminent)
                    .pillButtonBorder()
                    .tint(macLinksSectionRed)
                }
            }

            Text(localized("ListenBrainz support is currently in beta."))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(MacContentCardBackground())
    }

    private func performListenBrainzLogout() {
        listenBrainzAuth.disconnect()
    }
}
