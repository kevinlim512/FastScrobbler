import Foundation
import MediaPlayer
import OSLog

extension ScrobbleEngine {
    func renderStatus(_ s: PlaybackSession, settings _: TickSettings = TickSettings()) -> String {
        var bits = [NSLocalizedString("playing", comment: "")]
        if let reason = s.skipReason {
            bits.append(reason.statusText())
        } else if let blocker = autoScrobbleBlocker {
            bits.append(blocker.statusText())
        } else if s.hasScrobbleError {
            if s.queuedForRetry {
                bits.append(NSLocalizedString("Failed to scrobble now; queued for retry.", comment: ""))
            } else if let message = s.failureMessage, !message.isEmpty {
                bits.append(message)
            } else {
                bits.append(NSLocalizedString("error scrobbling", comment: ""))
            }
        }
        if let fallbackDurationMessage = fallbackDurationStatusText(for: s.track) {
            bits.append(fallbackDurationMessage)
        }
        if s.hasSentNowPlaying { bits.append(NSLocalizedString("now playing sent", comment: "")) }
        if s.hasScrobbled || s.didSubmitScrobble {
            if case .scrobbled(_, let queued) = s.scrobbleState, !queued.isEmpty {
                let names = queued.map(\.displayName).sorted().joined(separator: ", ")
                bits.append(String.localizedStringWithFormat(NSLocalizedString("scrobbled (%@ queued)", comment: ""), names))
            } else {
                bits.append(NSLocalizedString("scrobbled", comment: ""))
            }
        }
        if s.hasLovedOnThisSession { bits.append(NSLocalizedString("loved", comment: "")) }
        return bits.joined(separator: " | ")
    }

    func renderInactiveStatus(_ s: PlaybackSession, playbackState: MPMusicPlaybackState) -> String {
        var bits = [playbackState == .paused ? NSLocalizedString("paused", comment: "") : NSLocalizedString("Idle", comment: "")]

        if let reason = s.skipReason {
            bits.append(reason.statusText())
        } else if let blocker = autoScrobbleBlocker {
            bits.append(blocker.statusText())
        } else if s.hasScrobbleError {
            if s.queuedForRetry {
                bits.append(NSLocalizedString("Failed to scrobble now; queued for retry.", comment: ""))
            } else if let message = s.failureMessage, !message.isEmpty {
                bits.append(message)
            } else {
                bits.append(NSLocalizedString("error scrobbling", comment: ""))
            }
        } else if !s.hasScrobbled, isThresholdQualified(s, settings: TickSettings()) {
            bits.append(NSLocalizedString("Ready to scrobble when playback resumes.", comment: ""))
        }
        if let fallbackDurationMessage = fallbackDurationStatusText(for: s.track) {
            bits.append(fallbackDurationMessage)
        }
        if s.hasSentNowPlaying { bits.append(NSLocalizedString("now playing sent", comment: "")) }
        if s.hasScrobbled || s.didSubmitScrobble {
            if case .scrobbled(_, let queued) = s.scrobbleState, !queued.isEmpty {
                let names = queued.map(\.displayName).sorted().joined(separator: ", ")
                bits.append(String.localizedStringWithFormat(NSLocalizedString("scrobbled (%@ queued)", comment: ""), names))
            } else {
                bits.append(NSLocalizedString("scrobbled", comment: ""))
            }
        }
        if s.hasLovedOnThisSession { bits.append(NSLocalizedString("loved", comment: "")) }
        return bits.joined(separator: " | ")
    }

    func fallbackDurationStatusText(for track: Track) -> String? {
        guard track.usesFallbackDuration == true else { return nil }
        return NSLocalizedString(
            "Could not retrieve track duration from Music app; using fallback duration of 3 minutes.",
            comment: ""
        )
    }
    func setStatusText(_ newValue: String) {
        if statusText != newValue {
            statusText = newValue
        }
    }
}

// MARK: - Status Pill Helpers

extension ScrobbleEngine {
    public static func isNowPlayingSentStatus(_ part: String) -> Bool {
        let trimmed = part.trimmingCharacters(in: .whitespaces)
        let lower = trimmed.lowercased()
        if lower == "now playing sent" { return true }
        let localized = NSLocalizedString("now playing sent", comment: "").lowercased()
        return lower == localized
    }

    public static func isScrobbledStatus(_ part: String) -> Bool {
        let trimmed = part.trimmingCharacters(in: .whitespaces)
        let lower = trimmed.lowercased()

        if lower == "scrobbled" { return true }
        if lower.hasPrefix("scrobbled (") || lower.hasPrefix("scrobbled:") { return true }

        let scrobbledLower = NSLocalizedString("scrobbled", comment: "").lowercased()
        let scrobbledUpper = NSLocalizedString("Scrobbled", comment: "").lowercased()
        if lower == scrobbledLower || lower == scrobbledUpper {
            return true
        }

        let queuedTemplate = NSLocalizedString("scrobbled (%@ queued)", comment: "")
        if let prefix = queuedTemplate.components(separatedBy: "%@").first?.trimmingCharacters(in: .whitespaces).lowercased(),
           !prefix.isEmpty,
           lower.hasPrefix(prefix) {
            return true
        }

        let queuedRetryTemplate = NSLocalizedString("Scrobbled (%@ queued for retry)", comment: "")
        if let prefix = queuedRetryTemplate.components(separatedBy: "%@").first?.trimmingCharacters(in: .whitespaces).lowercased(),
           !prefix.isEmpty,
           lower.hasPrefix(prefix) {
            return true
        }

        return false
    }

    public static func isStatusPill(_ part: String) -> Bool {
        isNowPlayingSentStatus(part) || isScrobbledStatus(part)
    }

    public static func statusParts(from statusText: String) -> [String] {
        statusText
            .split(separator: "|")
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    public static func statusPills(from statusText: String) -> [String] {
        statusParts(from: statusText).filter { isStatusPill($0) }
    }

    public static func filteredStatusParts(from statusText: String) -> [String] {
        statusParts(from: statusText).filter { !isStatusPill($0) }
    }

    public struct ServiceStatusPill: Hashable, Identifiable {
        public enum Style: Hashable {
            case success
            case warning
            case neutral
        }

        public let text: String
        public let style: Style

        public var id: String { "\(text)_\(style)" }

        public init(text: String, style: Style) {
            self.text = text
            self.style = style
        }
    }

    public func statusPills(for service: ScrobbleService) -> [ServiceStatusPill] {
        guard let s = session else { return [] }
        var pills: [ServiceStatusPill] = []

        if s.sentNowPlayingServices.contains(service) {
            pills.append(ServiceStatusPill(text: NSLocalizedString("now playing sent", comment: ""), style: .neutral))
        }

        let isServiceScrobbled: Bool = {
            if s.scrobbledServices.contains(service) { return true }
            if case .scrobbled(_, let queued) = s.scrobbleState {
                return !queued.contains(service)
            }
            return false
        }()

        let isServiceQueued: Bool = {
            if s.queuedRetryServices.contains(service) { return true }
            if case .scrobbled(_, let queued) = s.scrobbleState {
                return queued.contains(service)
            }
            if case .failed(let queuedForRetry, _) = s.scrobbleState, queuedForRetry {
                return true
            }
            return false
        }()

        if isServiceScrobbled {
            pills.append(ServiceStatusPill(text: NSLocalizedString("scrobbled", comment: ""), style: .success))
        } else if isServiceQueued {
            pills.append(ServiceStatusPill(text: NSLocalizedString("queued for retry", comment: ""), style: .warning))
        }

        return pills
    }

    public func filteredStatusParts(for service: ScrobbleService) -> [String] {
        let parts = ScrobbleEngine.filteredStatusParts(from: statusText)
        if service != .lastfm {
            let lovedLocalized = NSLocalizedString("loved", comment: "").lowercased()
            return parts.filter { part in
                let lower = part.trimmingCharacters(in: .whitespaces).lowercased()
                return lower != "loved" && lower != lovedLocalized
            }
        }
        return parts
    }
}

