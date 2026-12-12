import Foundation
import MediaPlayer
import OSLog

extension ScrobbleEngine {
    enum ActivityKeys {
        static let userPaused = "FastScrobbler.ScrobbleEngine.userPaused"
    }

    enum ScrobbleState {
        case pending
        case skipped(ScrobbleSkipReason)
        case scrobbled(loved: Bool, queuedServices: Set<ScrobbleService> = [])
        case failed(queuedForRetry: Bool, message: String? = nil)

        var hasScrobbled: Bool {
            switch self {
            case .scrobbled, .skipped: return true
            case .pending, .failed: return false
            }
        }

        var skipReason: ScrobbleSkipReason? {
            if case .skipped(let r) = self { return r }
            return nil
        }

        var hasScrobbleError: Bool {
            if case .failed = self { return true }
            return false
        }

        var queuedForRetry: Bool {
            if case .failed(let queuedForRetry, _) = self { return queuedForRetry }
            return false
        }

        var didSubmitScrobble: Bool {
            if case .scrobbled = self { return true }
            return false
        }

        var hasLovedOnLastFM: Bool {
            if case .scrobbled(let loved, _) = self { return loved }
            return false
        }

        var failureMessage: String? {
            if case .failed(_, let message) = self { return message }
            return nil
        }
    }

    enum AutoScrobbleBlocker: Equatable {
        case inactivePlayback(playbackState: MPMusicPlaybackState, thresholdReached: Bool)
        case duplicate(ScrobbleSkipReason)
        case missingDuration
        case tooShort
        case throttled
        case invalidMetadata
        case retryableFailure(queued: Bool)
        case nonRetryableFailure(message: String)

        func statusText() -> String {
            switch self {
            case .inactivePlayback(let playbackState, let thresholdReached):
                if thresholdReached {
                    if playbackState == .paused {
                        return NSLocalizedString("Auto-scrobble is waiting for playback to resume.", comment: "")
                    }
                    return NSLocalizedString("Auto-scrobble is waiting for Music to report playback as active.", comment: "")
                }
                if playbackState == .paused {
                    return NSLocalizedString("Playback is paused.", comment: "")
                }
                return NSLocalizedString("Playback is not active.", comment: "")
            case .duplicate(let reason):
                return reason.statusText()
            case .missingDuration:
                return NSLocalizedString("Auto-scrobble is blocked because Music did not provide a duration.", comment: "")
            case .tooShort:
                return NSLocalizedString("Track is too short to auto-scrobble.", comment: "")
            case .throttled:
                return NSLocalizedString("Auto-scrobble is waiting before retrying.", comment: "")
            case .invalidMetadata:
                return ManualScrobbleError.missingRequiredMetadata.localizedDescription
            case .retryableFailure(let queued):
                if queued {
                    return NSLocalizedString("Failed to scrobble now; queued for retry.", comment: "")
                }
                return NSLocalizedString("Auto-scrobble could not be confirmed yet.", comment: "")
            case .nonRetryableFailure(let message):
                return message
            }
        }

        var diagnosticKey: String {
            switch self {
            case .inactivePlayback:
                return "inactivePlayback"
            case .duplicate:
                return "duplicate"
            case .missingDuration:
                return "missingDuration"
            case .tooShort:
                return "tooShort"
            case .throttled:
                return "throttled"
            case .invalidMetadata:
                return "invalidMetadata"
            case .retryableFailure(let queued):
                return queued ? "retryableQueued" : "retryableNotQueued"
            case .nonRetryableFailure:
                return "nonRetryableFailure"
            }
        }
    }

    // ProSettings values captured once per tick to avoid repeated UserDefaults reads.
    struct TickSettings {
        let preventDuplicates: Bool
        let thresholdFraction: Double
        let loveOnFavorite: Bool
        let sendNowPlayingAutomatically: Bool
        let metadataPreferences: ScrobbleMetadataPreferences

        init() {
            preventDuplicates = ProSettings.preventDuplicateScrobblesEnabled()
            thresholdFraction = ProSettings.scrobbleThresholdFraction()
            loveOnFavorite = ProSettings.loveOnFavoriteEnabled()
            sendNowPlayingAutomatically = AppSettings.sendNowPlayingAutomaticallyEnabled()
            metadataPreferences = .current
        }
    }

    struct RetryQueueDecision {
        let shouldRetry: Bool
        let queued: Bool
    }

    enum ScrobbleAttemptOutcome {
        case belowThreshold
        case inactivePlayback
        case missingDuration
        case tooShort
        case duplicate(ScrobbleSkipReason)
        case throttled
        case invalidMetadata
        case retryableFailure(queued: Bool)
        case nonRetryableFailure(message: String)
        case submitted
    }

    struct PlaybackSession {
        var track: Track
        var scrobbleTrack: Track? = nil
        var startedAt: Date
        var sentNowPlayingServices: Set<ScrobbleService> = []
        var scrobbledServices: Set<ScrobbleService> = []
        var queuedRetryServices: Set<ScrobbleService> = []
        var scrobbleState: ScrobbleState = .pending
        var accumulatedPlaySeconds: TimeInterval = 0
        var lastPlayObservedAt: Date?
        var lastPlayObservedPlaybackTimeSeconds: TimeInterval?
        var resumeWindowEndsAt: Date?
        var lastNowPlayingAttemptAt: Date?
        var lastScrobbleAttemptAt: Date?
        var hasObservedPlaybackProgress = false
        var hasObservedFallbackPlaybackProgress = false
        // Set when the initial playbackTime was 0 (stale sample); defer the cold-start dedupe
        // check until startedAt has been corrected on a subsequent tick.
        var pendingColdStartDedupeCheck = false

        var hasSentNowPlaying: Bool { !sentNowPlayingServices.isEmpty }
        var hasScrobbled: Bool { scrobbleState.hasScrobbled }
        var hasScrobbleError: Bool { scrobbleState.hasScrobbleError }
        var queuedForRetry: Bool { scrobbleState.queuedForRetry }
        var failureMessage: String? { scrobbleState.failureMessage }
        var didSubmitScrobble: Bool { scrobbleState.didSubmitScrobble }
        var hasLovedOnThisSession: Bool { scrobbleState.hasLovedOnLastFM }
        var skipReason: ScrobbleSkipReason? { scrobbleState.skipReason }
    }
}
