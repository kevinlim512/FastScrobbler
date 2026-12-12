import SwiftUI

struct MacAccountSettingsCard: View {
    @EnvironmentObject private var auth: LastFMAuthManager
    @EnvironmentObject private var engine: ScrobbleEngine
    @Environment(\.openURL) private var openURL

    @Binding var isConfirmingSignOut: Bool
    @Binding var isSigningInToLastFM: Bool
    @Binding var lastFMLoginErrorText: String?

    private func localized(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(localized("Last.fm Account"))
                    .font(.title3.weight(.semibold))
                Spacer()
                Text(auth.sessionKey != nil ? NSLocalizedString("Signed in", comment: "") : NSLocalizedString("Not connected", comment: ""))
                    .foregroundStyle(auth.sessionKey != nil ? .green : .secondary)
            }

            if auth.sessionKey != nil {
                HStack {
                    Text(localized("Username"))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(auth.username ?? NSLocalizedString("Loading…", comment: ""))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                        .textSelection(.enabled)
                }
                .font(.subheadline)
            }

            HStack(spacing: 12) {
                if !isConfirmingSignOut {
                    Button {
                        if let url = auth.freshProfileURL() {
                            openURL(url)
                        }
                    } label: {
                        Label(localized("View Profile"), systemImage: "person.circle")
                            .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .disabled(auth.sessionKey == nil || auth.profileURL == nil)
                }

                if auth.sessionKey == nil {
                    Button {
                        Task { await connectTapped() }
                    } label: {
                        Label(isSigningInToLastFM ? NSLocalizedString("Signing In…", comment: "") : NSLocalizedString("Sign In", comment: ""), systemImage: "person.crop.circle")
                            .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .tint(.blue)
                    .disabled(isSigningInToLastFM)
                } else {
                    if isConfirmingSignOut {
                        HStack(spacing: 8) {
                            Text(localized("Sign Out?"))
                                .foregroundStyle(.secondary)
                                .font(.headline)
                            Spacer()
                            Button(localized("Cancel")) {
                                isConfirmingSignOut = false
                            }
                            .buttonStyle(.bordered)
                            .pillButtonBorder()
                            Button(localized("Sign Out")) {
                                isConfirmingSignOut = false
                                performLogout()
                            }
                            .buttonStyle(.borderedProminent)
                            .pillButtonBorder()
                            .tint(.red)
                        }
                        .frame(minHeight: macSettingsButtonMinHeight)
                    } else {
                        Button {
                            isConfirmingSignOut = true
                        } label: {
                            Label(localized("Sign Out"), systemImage: "power")
                                .frame(maxWidth: .infinity, minHeight: macSettingsButtonMinHeight)
                        }
                        .buttonStyle(.bordered)
                        .pillButtonBorder()
                        .tint(.red)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(MacContentCardBackground())
    }

    private func performLogout() {
        auth.disconnect()
        engine.setUserPaused(false)
        engine.stop()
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
