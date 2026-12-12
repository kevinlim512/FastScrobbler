import SwiftUI

struct AccountSettingsPage: View {
    @EnvironmentObject private var auth: LastFMAuthManager
    @EnvironmentObject private var listenBrainzAuth: ListenBrainzAuthManager
    @EnvironmentObject private var engine: ScrobbleEngine
    @Environment(\.openURL) private var openURL

    @Binding var activeAlert: SettingsActiveAlert?
    @Binding var isSigningInToLastFM: Bool
    @Binding var lastFMLoginErrorText: String?
    @Binding var isShowingListenBrainzConnectSheet: Bool

    var body: some View {
        Form {
            Section("Last.fm Account") {
                HStack {
                    Text("Last.fm")
                    Spacer()
                    if auth.sessionKey != nil {
                        Text("Signed in")
                            .foregroundColor(.green)
                    } else {
                        Text("Not connected")
                            .foregroundColor(.secondary)
                    }
                }

                if auth.sessionKey != nil {
                    HStack {
                        Text("Username")
                        Spacer()
                        Text(auth.username ?? NSLocalizedString("Loading…", comment: ""))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                }

                let canViewProfile = (auth.sessionKey != nil && auth.profileURL != nil)
                Button {
                    if let url = auth.freshProfileURL() {
                        openURL(url)
                    }
                } label: {
                    Label {
                        Text("View Profile")
                            .fontWeight(.medium)
                    } icon: {
                        Image(systemName: "person.circle")
                    }
                    .foregroundStyle(canViewProfile ? Color.accentColor : .secondary)
                }
                .disabled(!canViewProfile)

                if auth.sessionKey != nil {
                    Button {
                        activeAlert = .logoutConfirmation
                    } label: {
                        Label {
                            Text("Sign Out")
                                .fontWeight(.medium)
                        } icon: {
                            Image(systemName: "power")
                        }
                        .foregroundStyle(Color.accentColor)
                    }
                } else {
                    Button {
                        Task { await connectTapped() }
                    } label: {
                        Label {
                            Text(isSigningInToLastFM ? NSLocalizedString("Signing In…", comment: "") : NSLocalizedString("Sign In", comment: ""))
                                .fontWeight(.medium)
                        } icon: {
                            Image(systemName: "person.crop.circle")
                        }
                        .foregroundStyle(Color.accentColor)
                    }
                    .disabled(isSigningInToLastFM)
                }
            }

            Section(header: Text("ListenBrainz Account"), footer: Text("ListenBrainz support is currently in beta.").foregroundStyle(.secondary)) {
                HStack {
                    Text("ListenBrainz")
                    Spacer()
                    if listenBrainzAuth.isConnected {
                        Text("Signed in")
                            .foregroundColor(.green)
                    } else {
                        Text("Not connected")
                            .foregroundColor(.secondary)
                    }
                }

                if listenBrainzAuth.isConnected {
                    if let username = listenBrainzAuth.username {
                        HStack {
                            Text("Username")
                            Spacer()
                            Text(username)
                                .foregroundColor(.secondary)
                                .textSelection(.enabled)
                        }
                    }

                    let canViewProfile = listenBrainzAuth.profileURL != nil
                    Button {
                        if let url = listenBrainzAuth.freshProfileURL() {
                            openURL(url)
                        }
                    } label: {
                        Label {
                            Text("View Profile")
                                .fontWeight(.medium)
                        } icon: {
                            Image(systemName: "person.circle")
                        }
                        .foregroundStyle(canViewProfile ? Color.accentColor : .secondary)
                    }
                    .disabled(!canViewProfile)

                    Button {
                        activeAlert = .listenBrainzLogoutConfirmation
                    } label: {
                        Label {
                            Text("Sign Out")
                                .fontWeight(.medium)
                        } icon: {
                            Image(systemName: "power")
                        }
                        .foregroundStyle(Color.accentColor)
                    }
                } else {
                    Button {
                        isShowingListenBrainzConnectSheet = true
                    } label: {
                        Label {
                            Text("Connect ListenBrainz")
                                .fontWeight(.medium)
                        } icon: {
                            Image(systemName: "waveform.path.ecg")
                        }
                        .foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
        .foregroundStyle(.primary)
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
    }

    @MainActor
    private func connectTapped() async {
        guard !isSigningInToLastFM else { return }
        isSigningInToLastFM = true
        lastFMLoginErrorText = nil
        defer { isSigningInToLastFM = false }

        do {
            try await auth.connect()
            engine.start()
        } catch {
            if error is CancellationError { return }
            lastFMLoginErrorText = error.localizedDescription
        }
    }
}
