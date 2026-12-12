import Foundation
import MediaPlayer
import OSLog

extension ScrobbleEngine {
    func shouldRetryScrobble(after error: Error) -> Bool {
        if let clientError = error as? LastFMClient.ClientError {
            return clientError.shouldRetryScrobble
        }
        if let lbError = error as? ListenBrainzClient.ClientError {
            return lbError.shouldRetryScrobble
        }
        return true
    }

    func enqueueRetryIfNeeded(
        track: Track,
        timestamp: Int,
        origin: ScrobbleBacklog.Origin,
        wasAppleMusicFavorite: Bool = false,
        pendingServices: Set<ScrobbleService> = [.lastfm, .listenbrainz],
        dedupeToleranceSeconds: Int,
        preventDuplicates: Bool,
        after error: Error,
        skipAmbiguousDelivery: Bool = false,
        scheduleBackgroundRetry: Bool = true
    ) async -> RetryQueueDecision {
        guard shouldRetryScrobble(after: error) else {
            return RetryQueueDecision(shouldRetry: false, queued: false)
        }
        guard !skipAmbiguousDelivery || !manualRetryDeliveryIsAmbiguous(error) else {
            return RetryQueueDecision(shouldRetry: true, queued: false)
        }

        let shouldEnqueue: Bool
        if preventDuplicates {
            let alreadyQueued = await backlog.containsSimilar(
                track: track,
                around: timestamp,
                toleranceSeconds: dedupeToleranceSeconds
            )
            shouldEnqueue = !alreadyQueued && !scrobbleLog.containsSimilar(
                track: track,
                around: timestamp,
                toleranceSeconds: dedupeToleranceSeconds
            )
        } else {
            shouldEnqueue = true
        }

        guard shouldEnqueue else {
            return RetryQueueDecision(shouldRetry: true, queued: false)
        }

        await backlog.enqueue(
            track: track,
            startTimestamp: timestamp,
            origin: origin,
            wasAppleMusicFavorite: wasAppleMusicFavorite,
            pendingServices: pendingServices,
            allowExactDuplicates: !preventDuplicates
        )

        if scheduleBackgroundRetry {
            BackgroundTaskManager.shared.scheduleAppRefresh()
            BackgroundTaskManager.shared.scheduleProcessingIfNeeded()
        }

        return RetryQueueDecision(shouldRetry: true, queued: true)
    }
    func allowLiveAutoScrobble(
        context: String,
        preventDuplicates: Bool,
        session s: PlaybackSession
    ) -> Bool {
#if canImport(UIKit)
        let applicationState = UIApplication.shared.applicationState
        let gracePeriodActive = BackgroundTaskManager.shared.isLiveScrobbleGracePeriodActive
        let duplicateOverrideActive = applicationState == .background && !gracePeriodActive && !preventDuplicates
        let isAllowed = applicationState != .background || gracePeriodActive || duplicateOverrideActive

        logger.info(
            "live auto-scrobble attempt — context: \(context, privacy: .public), appState: \(Self.describe(applicationState: applicationState), privacy: .public), graceActive: \(gracePeriodActive, privacy: .public), preventDuplicates: \(preventDuplicates, privacy: .public), duplicateOverride: \(duplicateOverrideActive, privacy: .public), allowed: \(isAllowed, privacy: .public), track: \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)"
        )

        if !isAllowed {
            logger.info(
                "blocking live auto-scrobble outside grace period — context: \(context, privacy: .public), preventDuplicates: \(preventDuplicates, privacy: .public), track: \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)"
            )
        }

        return isAllowed
#else
        _ = context
        _ = preventDuplicates
        _ = s
        return true
#endif
    }

#if canImport(UIKit)
    private static func describe(applicationState: UIApplication.State) -> String {
        switch applicationState {
        case .active:
            return "active"
        case .inactive:
            return "inactive"
        case .background:
            return "background"
        @unknown default:
            return "unknown"
        }
    }
#endif

    func clearAutoScrobbleBlocker() {
        if autoScrobbleBlocker != nil {
            autoScrobbleBlocker = nil
        }
        lastAutoScrobbleDiagnosticSignature = nil
    }

    func setAutoScrobbleBlocker(
        _ blocker: AutoScrobbleBlocker,
        session s: PlaybackSession? = nil,
        threshold: TimeInterval? = nil,
        rawPlaybackState: MPMusicPlaybackState? = nil,
        dedupeMatch: ScrobbleSkipReason? = nil
    ) {
        if autoScrobbleBlocker != blocker {
            autoScrobbleBlocker = blocker
        }
        guard let s else { return }

        let ts = Int(s.startedAt.timeIntervalSince1970.rounded(.down))
        let signature = "\(s.track.dedupeKey)|\(ts)|\(blocker.diagnosticKey)|\(String(describing: rawPlaybackState ?? observer.playbackState))|\(dedupeMatch.map { "\($0)" } ?? "none")"
        guard signature != lastAutoScrobbleDiagnosticSignature else { return }
        lastAutoScrobbleDiagnosticSignature = signature

        let thresholdValue = threshold ?? s.track.durationSeconds.map { $0 * TickSettings().thresholdFraction }
        let rawPlaybackTime = max(0, observer.playbackTimeSeconds)
        let thresholdText = thresholdValue.map { "\($0)" } ?? "n/a"
        let rawStateText = String(describing: rawPlaybackState ?? observer.playbackState)
        let dedupeText = dedupeMatch?.statusText() ?? "none"
        logger.info(
            "auto-scrobble blocker — reason: \(blocker.diagnosticKey, privacy: .public), trackKey: \(s.track.dedupeKey, privacy: .public), rawState: \(rawStateText, privacy: .public), raw: \(rawPlaybackTime, privacy: .public)s, accumulated: \(s.accumulatedPlaySeconds, privacy: .public)s, threshold: \(thresholdText, privacy: .public), startedAt: \(ts, privacy: .public), hasProgress: \(s.hasObservedPlaybackProgress, privacy: .public), pendingColdStartDedupe: \(s.pendingColdStartDedupeCheck, privacy: .public), dedupe: \(dedupeText, privacy: .public)"
        )
    }

    func logScrobbleAttemptOutcome(
        _ outcome: ScrobbleAttemptOutcome,
        session s: PlaybackSession,
        threshold: TimeInterval? = nil
    ) {
        let duration = s.track.durationSeconds ?? 0
        let rawPlaybackTime = max(0, observer.playbackTimeSeconds)
        let thresholdText = threshold.map { "\($0)" } ?? "n/a"

        switch outcome {
        case .belowThreshold:
            logger.debug("maybeScrobble: below threshold — accumulated \(s.accumulatedPlaySeconds, privacy: .public)s, raw \(rawPlaybackTime, privacy: .public)s, threshold \(thresholdText, privacy: .public)s for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)")
        case .inactivePlayback:
            logger.debug("maybeScrobble: inactive playback (\(String(describing: self.observer.playbackState), privacy: .public)) — accumulated \(s.accumulatedPlaySeconds, privacy: .public)s, raw \(rawPlaybackTime, privacy: .public)s for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)")
        case .missingDuration:
            logger.debug("maybeScrobble: missing duration for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)")
        case .tooShort:
            logger.debug("maybeScrobble: track too short (\(duration, privacy: .public)s) for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)")
        case .duplicate(let reason):
            logger.debug("maybeScrobble: duplicate skipped (\(reason.statusText(), privacy: .public)) for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)")
        case .throttled:
            logger.debug("maybeScrobble: throttled — last scrobble attempt was less than 15s ago for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)")
        case .invalidMetadata:
            logger.warning("maybeScrobble: invalid metadata for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)")
        case .retryableFailure(let queued):
            logger.warning("maybeScrobble: retryable failure for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public); queued=\(queued, privacy: .public)")
        case .nonRetryableFailure(let message):
            logger.warning("maybeScrobble: non-retryable failure for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public): \(message, privacy: .public)")
        case .submitted:
            logger.debug("maybeScrobble: submitted for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)")
        }
    }

    static func rawPlaybackTimeCrossedThreshold(
        _ rawPlaybackTime: TimeInterval,
        duration: TimeInterval,
        threshold: TimeInterval
    ) -> Bool {
        rawPlaybackTime >= threshold &&
            rawPlaybackTime <= duration + rawPlaybackThresholdToleranceSeconds
    }

    func trackForScrobble(_ track: Track, settings: TickSettings = TickSettings()) -> Track {
        track.applyingScrobbleMetadataPreferences(settings.metadataPreferences)
    }

    func skipReason(for track: Track, around timestamp: Int, toleranceSeconds: Int) async -> ScrobbleSkipReason? {
        if let item = await backlog.mostSimilar(track: track, around: timestamp, toleranceSeconds: toleranceSeconds) {
            return .foundInBacklog(startTimestamp: item.startTimestamp)
        }
        if let entry = scrobbleLog.mostSimilar(track: track, around: timestamp, toleranceSeconds: toleranceSeconds) {
            return .foundInLog(startTimestamp: entry.startTimestamp)
        }
        return nil
    }

    func skipReasonForMostRecent(dedupeKey: String) async -> ScrobbleSkipReason? {
        if await backlog.isMostRecentScrobble(dedupeKey: dedupeKey) { return .mostRecentMatch }
        if scrobbleLog.isMostRecentScrobble(dedupeKey: dedupeKey) { return .mostRecentMatch }
        return nil
    }
    func manualRetryDeliveryIsAmbiguous(_ error: Error) -> Bool {
        if error is DecodingError { return true }
        if let clientError = error as? LastFMClient.ClientError {
            switch clientError {
            case .invalidResponse:
                return true
            case .httpStatus:
                return false
            case .missingApiKey, .missingApiSecret, .missingSessionKey, .invalidBaseURL, .invalidRequestURL, .apiError, .scrobbleIgnored:
                return false
            }
        }

        let nsError = error as NSError
        guard nsError.domain == NSURLErrorDomain else { return false }
        switch URLError.Code(rawValue: nsError.code) {
        case .timedOut, .networkConnectionLost, .badServerResponse, .cannotParseResponse:
            return true
        default:
            return false
        }
    }
}
