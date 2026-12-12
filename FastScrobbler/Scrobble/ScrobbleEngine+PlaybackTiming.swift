import Foundation
import MediaPlayer
import OSLog

extension ScrobbleEngine {
    func livePlaybackSnapshot() -> LivePlaybackSnapshot? {
        guard let session else { return nil }

        let playbackState = normalizedPlaybackStateForAutoScrobbling(
            session: session,
            rawPlaybackState: observer.playbackState,
            rawPlaybackTime: max(0, observer.playbackTimeSeconds),
            now: Date()
        )
        let track = session.scrobbleTrack ?? trackForScrobble(session.track)
        guard let durationSeconds = track.durationSeconds, durationSeconds > 0 else { return nil }
        guard autoStartTimestampIsReliable(session) else { return nil }

        return LivePlaybackSnapshot(
            track: track,
            startedAt: session.startedAt,
            expectedEndAt: session.startedAt.addingTimeInterval(durationSeconds),
            playbackState: playbackState,
            isActivelyTracking: isRunning && !isUserPaused && playbackState == .playing
        )
    }

    func liveDisplayedPlayedSeconds(for track: Track) -> TimeInterval {
        let rawPlaybackTime = max(0, observer.playbackTimeSeconds)
        let currentTrackKey = observer.track?.dedupeKey
        let matchingSession: PlaybackSession?
        if let session, session.track.dedupeKey == currentTrackKey {
            matchingSession = session
        } else {
            matchingSession = nil
        }

        let selectedPlayedSeconds: TimeInterval
        if track.usesFallbackDuration == true {
            if let matchingSession {
                selectedPlayedSeconds = computeEffectivePlayedSeconds(for: matchingSession, rawPlaybackTime: rawPlaybackTime)
            } else {
                selectedPlayedSeconds = rawPlaybackTime
            }
        } else {
            if let matchingSession {
                selectedPlayedSeconds = computeDisplayPlaybackSeconds(for: matchingSession, rawPlaybackTime: rawPlaybackTime)
            } else {
                selectedPlayedSeconds = rawPlaybackTime
            }
        }

        let clampedPlayedSeconds = max(0, selectedPlayedSeconds)
        if let durationSeconds = track.durationSeconds, durationSeconds > 0 {
            return min(clampedPlayedSeconds, durationSeconds)
        }
        return clampedPlayedSeconds
    }
    func shouldSelfCountFallbackPlayTime(
        track: Track,
        playbackState: MPMusicPlaybackState,
        playbackDelta: TimeInterval,
        wallDelta: TimeInterval
    ) -> Bool {
        track.usesFallbackDuration == true &&
        playbackState == .playing &&
        wallDelta > 0 &&
        playbackDelta <= 0
    }

    func clampAccumulatedPlaySeconds(_ session: inout PlaybackSession) {
        guard let duration = session.track.durationSeconds, duration > 0 else { return }
        session.accumulatedPlaySeconds = min(session.accumulatedPlaySeconds, duration)
    }

    func computeDisplayPlaybackSeconds(for session: PlaybackSession?, rawPlaybackTime: TimeInterval? = nil) -> TimeInterval {
        guard let session else { return 0 }
        let raw = max(0, rawPlaybackTime ?? observer.playbackTimeSeconds)
        if let duration = session.track.durationSeconds, duration > 0 {
            return min(raw, duration)
        }
        return raw
    }

    func computeEffectivePlayedSeconds(for session: PlaybackSession?, rawPlaybackTime: TimeInterval? = nil) -> TimeInterval {
        guard let session else { return 0 }
        let raw = max(0, rawPlaybackTime ?? observer.playbackTimeSeconds)
        let effective = max(session.accumulatedPlaySeconds, raw)
        if let duration = session.track.durationSeconds, duration > 0 {
            return min(effective, duration)
        }
        return effective
    }

    func syncEffectivePlayedSeconds(for session: PlaybackSession?, rawPlaybackTime: TimeInterval? = nil) {
        displayPlaybackSeconds = computeDisplayPlaybackSeconds(for: session, rawPlaybackTime: rawPlaybackTime)
        effectivePlayedSeconds = computeEffectivePlayedSeconds(for: session, rawPlaybackTime: rawPlaybackTime)
    }
    func makeNewPlaybackSession(
        track current: Track,
        startedAt: Date,
        playbackTime rawPlaybackTime: TimeInterval,
        gapSeconds: TimeInterval?,
        now: Date,
        settings: TickSettings
    ) async -> PlaybackSession {
        let playbackTime = max(0, rawPlaybackTime)
        var newSession = PlaybackSession(track: current, startedAt: startedAt)
        newSession.scrobbleTrack = trackForScrobble(current, settings: settings)
        newSession.accumulatedPlaySeconds = playbackTime
        newSession.lastPlayObservedAt = now
        newSession.lastPlayObservedPlaybackTimeSeconds = playbackTime

        #if os(iOS)
        if gapSeconds == nil || gapSeconds! > 12 {
            newSession.resumeWindowEndsAt = now.addingTimeInterval(12)
        }
        #endif

        guard settings.preventDuplicates else { return newSession }

        // On a cold start (session == nil), the previous session's scrobbleState is lost.
        // Re-check the scrobble log so we don't double-scrobble the same song after a force-close/reopen.
        if observer.playbackState != .playing {
            // When not playing, startedAt is unreliable for timestamp-based dedupe.
            // Instead, suppress auto-scrobble if this track is the most recent scrobble.
            let trackToCheck = trackForScrobble(current, settings: settings)
            if let reason = await skipReasonForMostRecent(dedupeKey: trackToCheck.dedupeKey) {
                newSession.scrobbleState = .skipped(reason)
                logger.debug("Restored skipped for \(current.artist, privacy: .public) - \(current.title, privacy: .public) (cold start dedupe, paused)")
            }
        } else if rawPlaybackTime <= 0 || gapSeconds == nil || gapSeconds! > 12 {
            // Cold starts and long resume gaps can produce stale playback positions. Defer timestamp-based
            // dedupe until the observer has shown forward playback progression and startedAt is trustworthy.
            newSession.pendingColdStartDedupeCheck = true
            logger.debug("Deferring cold-start dedupe for \(current.artist, privacy: .public) - \(current.title, privacy: .public) (playbackTime \(rawPlaybackTime, privacy: .public)s, gap \(gapSeconds.map { "\($0)" } ?? "nil", privacy: .public)s)")
        } else {
            let trackToCheck = trackForScrobble(current, settings: settings)
            let ts = Int(startedAt.timeIntervalSince1970.rounded(.down))
            if let reason = await skipReason(for: trackToCheck, around: ts, toleranceSeconds: 30) {
                newSession.scrobbleState = .skipped(reason)
                logger.debug("Restored skipped for \(current.artist, privacy: .public) - \(current.title, privacy: .public) (cold start dedupe)")
            }
        }

        return newSession
    }
    func isThresholdQualified(_ s: PlaybackSession, settings: TickSettings) -> Bool {
        guard let duration = s.track.durationSeconds, duration > 0 else { return false }
        guard duration >= 30 else { return false }

        let threshold = duration * settings.thresholdFraction
        let rawPlaybackTime = max(0, observer.playbackTimeSeconds)
        let thresholdPlaybackTime = thresholdQualifiedPlaybackSeconds(for: s, rawPlaybackTime: rawPlaybackTime)
        return Self.rawPlaybackTimeCrossedThreshold(
            thresholdPlaybackTime,
            duration: duration,
            threshold: threshold
        )
    }

    func thresholdQualifiedPlaybackSeconds(
        for session: PlaybackSession,
        rawPlaybackTime: TimeInterval? = nil
    ) -> TimeInterval {
        let raw = max(0, rawPlaybackTime ?? observer.playbackTimeSeconds)
        if session.track.usesFallbackDuration == true {
            return computeEffectivePlayedSeconds(for: session, rawPlaybackTime: raw)
        }
        return raw
    }

    func autoStartTimestampIsReliable(_ s: PlaybackSession) -> Bool {
        guard !s.pendingColdStartDedupeCheck else {
            return s.track.usesFallbackDuration == true && s.hasObservedFallbackPlaybackProgress
        }
        return s.hasObservedPlaybackProgress || (s.track.usesFallbackDuration == true && s.hasObservedFallbackPlaybackProgress)
    }

    func normalizedPlaybackStateForAutoScrobbling(
        session s: PlaybackSession,
        rawPlaybackState: MPMusicPlaybackState,
        rawPlaybackTime: TimeInterval,
        now: Date
    ) -> MPMusicPlaybackState {
#if os(macOS)
        guard rawPlaybackState != .playing else { return .playing }
        guard let lastAt = s.lastPlayObservedAt, let lastPlaybackTime = s.lastPlayObservedPlaybackTimeSeconds else {
            return rawPlaybackState
        }

        let wallDelta = now.timeIntervalSince(lastAt)
        let playbackDelta = rawPlaybackTime - lastPlaybackTime
        guard wallDelta > 0, wallDelta <= 3 else { return rawPlaybackState }
        guard playbackDelta >= 0.75, playbackDelta <= wallDelta + 0.75 else { return rawPlaybackState }

        logger.debug(
            "Normalizing playback state for auto-scrobble — raw state \(String(describing: rawPlaybackState), privacy: .public), trackKey \(s.track.dedupeKey, privacy: .public), playback advanced \(playbackDelta, privacy: .public)s over \(wallDelta, privacy: .public)s"
        )
        return .playing
#else
        return rawPlaybackState
#endif
    }
}
