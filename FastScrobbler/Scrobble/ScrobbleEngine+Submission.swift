import Foundation
import MediaPlayer
import OSLog

extension ScrobbleEngine {
    func scrobbleNow(force: Bool = true) async {
        let now = Date()

        if let last = lastManualScrobbleAttemptAt, now.timeIntervalSince(last) < 0.5 { return }
        lastManualScrobbleAttemptAt = now

        guard auth.sessionKey != nil || listenBrainzAuth.isConnected else {
            setStatusText(NSLocalizedString("Connect Last.fm or ListenBrainz to scrobble.", comment: ""))
            await LiveActivityManager.shared.update(
                status: statusText,
                track: observer.track,
                lastEventAt: now,
                isActivelyScrobbling: false
            )
            return
        }

        guard let current = observer.track else {
            setStatusText(NSLocalizedString("No now-playing track.", comment: ""))
            await LiveActivityManager.shared.update(
                status: statusText,
                track: nil,
                lastEventAt: now,
                isActivelyScrobbling: false
            )
            return
        }

        let settings = TickSettings()
        let trackToScrobble = trackForScrobble(current, settings: settings)

        if settings.preventDuplicates,
           let s = session,
           s.track.dedupeKey == current.dedupeKey,
           s.hasScrobbled
        {
            let status = observer.playbackState == .playing ? renderStatus(s, settings: settings) : renderInactiveStatus(s, playbackState: observer.playbackState)
            setStatusText(status)
            await LiveActivityManager.shared.update(
                status: statusText,
                track: current,
                lastEventAt: now,
                isActivelyScrobbling: true
            )
            return
        }

        setStatusText(NSLocalizedString("Scrobbling…", comment: ""))
        await LiveActivityManager.shared.update(
            status: statusText,
            track: current,
            lastEventAt: now,
            isActivelyScrobbling: true,
            throttleSeconds: 0
        )

        let playbackTime = max(0, observer.playbackTimeSeconds)
        let startedAt: Date = {
            if let s = session, s.track.dedupeKey == current.dedupeKey { return s.startedAt }
            return now.addingTimeInterval(-playbackTime)
        }()
        let ts = currentTrackManualTimestamp(for: trackToScrobble, triggeredAt: now)
        let dedupeToleranceSeconds = 10

        let manualSkipReason: ScrobbleSkipReason?
        if settings.preventDuplicates {
            manualSkipReason = await skipReason(for: trackToScrobble, around: ts, toleranceSeconds: dedupeToleranceSeconds)
        } else {
            manualSkipReason = nil
        }

        if let reason = manualSkipReason {
            if var s = session, s.track.dedupeKey == current.dedupeKey {
                s.scrobbleState = .skipped(reason)
                session = s
            }
            setStatusText(reason.statusText(now: now))
            await LiveActivityManager.shared.update(
                status: statusText,
                track: current,
                lastEventAt: now,
                isActivelyScrobbling: true
            )
            return
        }

        guard ts >= 1 else {
            logger.error("scrobbleNow: invalid timestamp \(ts, privacy: .public) for \(trackToScrobble.artist, privacy: .public) - \(trackToScrobble.title, privacy: .public); discarding")
            setStatusText(NSLocalizedString("Failed to scrobble now; queued for retry.", comment: ""))
            return
        }

        if trackToScrobble.artist.trimmingCharacters(in: .whitespaces).isEmpty ||
           trackToScrobble.title.trimmingCharacters(in: .whitespaces).isEmpty {
            setStatusText(NSLocalizedString("Missing required track metadata.", comment: ""))
            await LiveActivityManager.shared.update(
                status: statusText,
                track: current,
                lastEventAt: now,
                isActivelyScrobbling: false
            )
            return
        }

        let shouldLoveOnLastFM = observer.track?.favoriteID == current.favoriteID && observer.isNowPlayingLovedInAppleMusic == true

        var activeServices: Set<ScrobbleService> = []
        if auth.sessionKey != nil { activeServices.insert(.lastfm) }
        if listenBrainzAuth.isConnected { activeServices.insert(.listenbrainz) }

        var failedServices: Set<ScrobbleService> = []
        var lastFMError: Error?
        var lovedOnLastFM = false

        if activeServices.contains(.lastfm), let sessionKey = auth.sessionKey, let lastFMClient = try? LastFMClient() {
            do {
                try await lastFMClient.scrobble(track: trackToScrobble, sessionKey: sessionKey, startTimestamp: ts)
                if shouldLoveOnLastFM, ProSettings.loveOnFavoriteEnabled() {
                    do {
                        try await lastFMClient.love(track: trackToScrobble, sessionKey: sessionKey)
                        lovedOnLastFM = true
                    } catch {
                        // Non-fatal
                    }
                }
            } catch {
                lastFMError = error
                failedServices.insert(.lastfm)
                logger.warning("Last.fm scrobble failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        if activeServices.contains(.listenbrainz), let userToken = listenBrainzAuth.userToken, !userToken.isEmpty {
            do {
                try await ListenBrainzClient().submitScrobble(
                    track: trackToScrobble,
                    timestamp: Date(timeIntervalSince1970: TimeInterval(ts)),
                    userToken: userToken
                )
            } catch {
                failedServices.insert(.listenbrainz)
                logger.warning("ListenBrainz scrobble failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        let succeededServices = activeServices.subtracting(failedServices)

        if !succeededServices.isEmpty {
            scrobbleLog.record(
                track: trackToScrobble,
                startTimestamp: ts,
                source: .live,
                lovedOnLastFM: lovedOnLastFM,
                allowExactDuplicates: !settings.preventDuplicates
            )
#if os(iOS)
            AppReviewManager.shared.recordSuccessfulScrobble()
#endif
            clearAutoScrobbleBlocker()
        }

        if !failedServices.isEmpty {
            let sampleError = lastFMError ?? ListenBrainzClient.ClientError.invalidResponse
            _ = await enqueueRetryIfNeeded(
                track: trackToScrobble,
                timestamp: ts,
                origin: .live,
                wasAppleMusicFavorite: shouldLoveOnLastFM,
                pendingServices: failedServices,
                dedupeToleranceSeconds: 10,
                preventDuplicates: settings.preventDuplicates,
                after: sampleError
            )
        }

        if succeededServices.isEmpty {
            setStatusText(NSLocalizedString("Failed to scrobble now; queued for retry.", comment: ""))
            if var s = session, s.track.dedupeKey == current.dedupeKey {
                s.queuedRetryServices.formUnion(failedServices)
                session = s
            }
            await LiveActivityManager.shared.update(
                status: statusText,
                track: current,
                lastEventAt: now,
                isActivelyScrobbling: false
            )
        } else {
            var s: PlaybackSession = {
                if let existing = session, existing.track.dedupeKey == current.dedupeKey { return existing }
                var fresh = PlaybackSession(track: current, startedAt: startedAt)
                fresh.accumulatedPlaySeconds = playbackTime
                fresh.lastPlayObservedAt = now
                fresh.lastPlayObservedPlaybackTimeSeconds = playbackTime
                return fresh
            }()
            s.scrobbleState = .scrobbled(loved: lovedOnLastFM, queuedServices: failedServices)
            s.scrobbledServices.formUnion(succeededServices)
            s.queuedRetryServices.formUnion(failedServices)
            session = s
            lastLiveActivityEventAt = Date()

            let status = observer.playbackState == .playing ? renderStatus(s, settings: settings) : renderInactiveStatus(s, playbackState: observer.playbackState)
            setStatusText(status)
            await LiveActivityManager.shared.update(
                status: statusText,
                track: current,
                lastEventAt: lastLiveActivityEventAt,
                isActivelyScrobbling: true,
                throttleSeconds: 0
            )
        }
    }

    func attemptProjectedBackgroundScrobble(maxProjectionSeconds: TimeInterval) async -> Bool {
        guard maxProjectionSeconds > 0 else {
            logger.info("projected background scrobble decision — reason: projection window disabled")
            return false
        }
        guard auth.sessionKey != nil || listenBrainzAuth.isConnected else {
            logger.info("projected background scrobble decision — reason: missing active session")
            return false
        }
        guard let s0 = session else {
            logger.info("projected background scrobble decision — reason: no active session")
            return false
        }
        var s = s0
        guard let current = observer.track else {
            logger.info("projected background scrobble decision — reason: missing current track")
            return false
        }
        guard s.track.dedupeKey == current.dedupeKey else {
            logger.info("projected background scrobble decision — reason: session/current track mismatch, track: \(current.artist, privacy: .public) - \(current.title, privacy: .public)")
            return false
        }
        guard !s.hasScrobbled else {
            logProjectedBackgroundScrobbleDecision(reason: "already scrobbled or skipped", session: s, threshold: nil, rawPlaybackTime: max(0, observer.playbackTimeSeconds))
            return true
        }
        guard let duration = s.track.durationSeconds, duration > 0 else {
            logProjectedBackgroundScrobbleDecision(reason: "missing duration", session: s, threshold: nil, rawPlaybackTime: max(0, observer.playbackTimeSeconds))
            return false
        }
        guard duration >= 30 else {
            logProjectedBackgroundScrobbleDecision(reason: "track too short", session: s, threshold: nil, rawPlaybackTime: max(0, observer.playbackTimeSeconds))
            return false
        }

        let settings = TickSettings()
        let threshold = duration * settings.thresholdFraction

        let now = Date()
        let rawPlaybackTime = max(0, observer.playbackTimeSeconds)
        let lastObservedAt = s.lastPlayObservedAt ?? s.startedAt
        let timeSinceLastObservation = max(0, now.timeIntervalSince(lastObservedAt))
        let maxProjectionWindow = maxProjectionSeconds
        let projectionSeconds = min(timeSinceLastObservation, maxProjectionWindow)
        let baselinePlayedSeconds = s.accumulatedPlaySeconds
        let crediblePlayedSeconds = baselinePlayedSeconds + projectionSeconds

        guard crediblePlayedSeconds >= threshold else {
            logProjectedBackgroundScrobbleDecision(
                reason: "below projected threshold",
                session: s,
                threshold: threshold,
                rawPlaybackTime: rawPlaybackTime
            )
            return false
        }

        let projectedPlayedSeconds = max(threshold, crediblePlayedSeconds)
        s.accumulatedPlaySeconds = min(duration, projectedPlayedSeconds)
        s.lastPlayObservedAt = now
        s.lastPlayObservedPlaybackTimeSeconds = rawPlaybackTime

        s = await maybeSendNowPlaying(s, settings: settings)

        guard allowLiveAutoScrobble(
            context: "projectedBackground",
            preventDuplicates: settings.preventDuplicates,
            session: s
        ) else {
            return false
        }

        logger.info(
            "attempting projected background scrobble — accumulated \(s.accumulatedPlaySeconds, privacy: .public)s, raw \(rawPlaybackTime, privacy: .public)s, threshold \(threshold, privacy: .public)s for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public)"
        )

        s = await maybeScrobble(s, settings: settings)
        session = s
        setStatusText(renderStatus(s, settings: settings))
        await LiveActivityManager.shared.update(
            status: statusText,
            track: s.track,
            lastEventAt: lastLiveActivityEventAt == .distantPast ? Date() : lastLiveActivityEventAt,
            isActivelyScrobbling: true
        )
        let reason: String = {
            if s.hasScrobbled { return "submitted" }
            if let skipReason = s.skipReason { return "skipped: \(skipReason.statusText())" }
            return "attempted"
        }()
        logProjectedBackgroundScrobbleDecision(reason: reason, session: s, threshold: threshold, rawPlaybackTime: rawPlaybackTime)
        return s.hasScrobbled
    }

    func logProjectedBackgroundScrobbleDecision(
        reason: String,
        session s: PlaybackSession,
        threshold: TimeInterval?,
        rawPlaybackTime: TimeInterval
    ) {
        let thresholdValue = threshold ?? (s.track.durationSeconds.map { $0 * TickSettings().thresholdFraction } ?? 0)
        let crediblePlayedSeconds = min(s.track.durationSeconds ?? .greatestFiniteMagnitude, max(s.accumulatedPlaySeconds, rawPlaybackTime))
        let remainingToThreshold = threshold == nil ? 0 : thresholdValue - crediblePlayedSeconds
        logger.info(
            "projected background scrobble decision — reason: \(reason, privacy: .public), track: \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public), accumulated: \(s.accumulatedPlaySeconds, privacy: .public)s, raw: \(rawPlaybackTime, privacy: .public)s, threshold: \(thresholdValue, privacy: .public)s, remaining: \(remainingToThreshold, privacy: .public)s"
        )
    }
    func currentTrackManualTimestamp(for track: Track, triggeredAt: Date) -> Int {
        let baseTimestamp = max(1, Int(triggeredAt.timeIntervalSince1970.rounded(.down)))

        let timestamp: Int
        if lastManualScrobbleTrackKey == track.dedupeKey,
           lastManualScrobbleBaseTimestamp == baseTimestamp,
           let lastTimestamp = lastManualScrobbleTimestamp
        {
            // Decrement to avoid a duplicate timestamp for the same track on rapid re-taps.
            // Floor at 1 because Last.fm rejects timestamp 0.
            timestamp = max(1, lastTimestamp - 1)
        } else {
            timestamp = baseTimestamp
        }

        lastManualScrobbleTrackKey = track.dedupeKey
        lastManualScrobbleBaseTimestamp = baseTimestamp
        lastManualScrobbleTimestamp = timestamp
        return timestamp
    }
    func maybeLoveOnLastFMAfterScrobble(
        _ s: PlaybackSession,
        trackToLove: Track,
        sessionKey: String,
        client: LastFMClient,
        wasAppleMusicFavorite: Bool,
        settings: TickSettings
    ) async -> PlaybackSession {
        var s = s
        guard wasAppleMusicFavorite else { return s }
        guard settings.loveOnFavorite else { return s }
        guard !s.hasLovedOnThisSession else { return s }

        do {
            try await client.love(track: trackToLove, sessionKey: sessionKey)
            // Preserve scrobbled state while marking loved.
            s.scrobbleState = .scrobbled(loved: true)
            s.scrobbledServices.insert(.lastfm)
            lastLiveActivityEventAt = Date()
            await LiveActivityManager.shared.update(
                status: NSLocalizedString("Loved on Last.fm", comment: ""),
                track: s.track,
                lastEventAt: lastLiveActivityEventAt,
                isActivelyScrobbling: true,
                throttleSeconds: 0
            )
        } catch {
            // Keep silent; favouriting stays in Apple Music even if Last.fm call fails.
        }

        return s
    }

    func maybeSendNowPlaying(_ s: PlaybackSession, settings: TickSettings) async -> PlaybackSession {
        var s = s
        guard settings.sendNowPlayingAutomatically else { return s }
        guard observer.playbackState == .playing else { return s }

        var activeServices: Set<ScrobbleService> = []
        if auth.sessionKey != nil { activeServices.insert(.lastfm) }
        if listenBrainzAuth.isConnected { activeServices.insert(.listenbrainz) }

        let pendingServices = activeServices.subtracting(s.sentNowPlayingServices)
        guard !pendingServices.isEmpty else { return s }

        let now = Date()
        if let last = s.lastNowPlayingAttemptAt, now.timeIntervalSince(last) < 10 { return s }
        s.lastNowPlayingAttemptAt = now

        let trackToSend = s.scrobbleTrack ?? trackForScrobble(s.track, settings: settings)
        var sentAny = false

        if pendingServices.contains(.lastfm), let sessionKey = auth.sessionKey, let client = try? LastFMClient() {
            do {
                try await client.updateNowPlaying(track: trackToSend, sessionKey: sessionKey)
                s.sentNowPlayingServices.insert(.lastfm)
                sentAny = true
            } catch {
                logger.warning("Last.fm updateNowPlaying failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        if pendingServices.contains(.listenbrainz), let userToken = listenBrainzAuth.userToken, !userToken.isEmpty {
            do {
                try await ListenBrainzClient().sendNowPlaying(track: trackToSend, userToken: userToken)
                s.sentNowPlayingServices.insert(.listenbrainz)
                sentAny = true
            } catch {
                logger.warning("ListenBrainz updateNowPlaying failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        if sentAny {
            lastLiveActivityEventAt = Date()
            await LiveActivityManager.shared.update(
                status: NSLocalizedString("Now Playing", comment: ""),
                track: s.track,
                lastEventAt: lastLiveActivityEventAt,
                isActivelyScrobbling: true,
                throttleSeconds: 0
            )
        }
        return s
    }

    func maybeScrobble(_ s: PlaybackSession, settings: TickSettings) async -> PlaybackSession {
        var s = s
        guard !s.hasScrobbled else {
            if let reason = s.skipReason {
                setAutoScrobbleBlocker(.duplicate(reason), session: s)
            } else {
                clearAutoScrobbleBlocker()
            }
            logScrobbleAttemptOutcome(.duplicate(s.skipReason ?? .sessionAlreadyScrobbled), session: s)
            return s
        }
        guard observer.playbackState == .playing else {
            setAutoScrobbleBlocker(
                .inactivePlayback(playbackState: observer.playbackState, thresholdReached: isThresholdQualified(s, settings: settings)),
                session: s,
                threshold: s.track.durationSeconds.map { $0 * settings.thresholdFraction },
                rawPlaybackState: observer.playbackState
            )
            logScrobbleAttemptOutcome(.inactivePlayback, session: s)
            return s
        }

        guard let duration = s.track.durationSeconds, duration > 0 else {
            setAutoScrobbleBlocker(.missingDuration, session: s)
            logScrobbleAttemptOutcome(.missingDuration, session: s)
            return s
        }
        guard duration >= 30 else {
            setAutoScrobbleBlocker(.tooShort, session: s, threshold: duration * settings.thresholdFraction)
            logScrobbleAttemptOutcome(.tooShort, session: s)
            return s
        }

        let now = Date()
        let threshold = duration * settings.thresholdFraction
        let rawPlaybackTime = max(0, observer.playbackTimeSeconds)
        let thresholdPlaybackTime = thresholdQualifiedPlaybackSeconds(for: s, rawPlaybackTime: rawPlaybackTime)
        if !Self.rawPlaybackTimeCrossedThreshold(
            thresholdPlaybackTime,
            duration: duration,
            threshold: threshold
        ) {
            clearAutoScrobbleBlocker()
            logScrobbleAttemptOutcome(.belowThreshold, session: s, threshold: threshold)
            return s
        }

        let trackToValidate = s.scrobbleTrack ?? trackForScrobble(s.track, settings: settings)
        if trackToValidate.artist.trimmingCharacters(in: .whitespaces).isEmpty ||
           trackToValidate.title.trimmingCharacters(in: .whitespaces).isEmpty {
            setAutoScrobbleBlocker(.invalidMetadata, session: s, threshold: threshold)
            logScrobbleAttemptOutcome(.invalidMetadata, session: s)
            s.scrobbleState = .failed(queuedForRetry: false, message: ManualScrobbleError.missingRequiredMetadata.localizedDescription)
            return s
        }

        if let last = s.lastScrobbleAttemptAt, now.timeIntervalSince(last) < 15 {
            setAutoScrobbleBlocker(.throttled, session: s, threshold: threshold)
            logScrobbleAttemptOutcome(.throttled, session: s)
            return s
        }

        let ts = Int(s.startedAt.timeIntervalSince1970.rounded(.down))
        guard ts >= 1 else {
            logger.error("maybeScrobble: invalid timestamp \(ts, privacy: .public) for \(s.track.artist, privacy: .public) - \(s.track.title, privacy: .public); discarding")
            setAutoScrobbleBlocker(.nonRetryableFailure(message: ManualScrobbleError.invalidTimestamp.localizedDescription), session: s, threshold: threshold)
            s.scrobbleState = .failed(queuedForRetry: false, message: ManualScrobbleError.invalidTimestamp.localizedDescription)
            return s
        }

        let trackToScrobble = s.scrobbleTrack ?? trackForScrobble(s.track, settings: settings)
        let dedupeToleranceSeconds = 10
        if settings.preventDuplicates,
           let reason = await skipReason(for: trackToScrobble, around: ts, toleranceSeconds: dedupeToleranceSeconds)
        {
            setAutoScrobbleBlocker(.duplicate(reason), session: s, threshold: threshold, dedupeMatch: reason)
            logScrobbleAttemptOutcome(.duplicate(reason), session: s)
            s.scrobbleState = .skipped(reason)
            return s
        }

        guard allowLiveAutoScrobble(
            context: "autoThreshold",
            preventDuplicates: settings.preventDuplicates,
            session: s
        ) else {
            return s
        }

        s.lastScrobbleAttemptAt = now
        let shouldLoveOnLastFM = observer.track?.favoriteID == s.track.favoriteID && observer.isNowPlayingLovedInAppleMusic == true

        var activeServices: Set<ScrobbleService> = []
        if auth.sessionKey != nil { activeServices.insert(.lastfm) }
        if listenBrainzAuth.isConnected { activeServices.insert(.listenbrainz) }

        var failedServices: Set<ScrobbleService> = []
        var lastFMError: Error?
        var lovedOnLastFM = false

        if activeServices.contains(.lastfm), let sessionKey = auth.sessionKey, let lastFMClient = try? LastFMClient() {
            do {
                try await lastFMClient.scrobble(track: trackToScrobble, sessionKey: sessionKey, startTimestamp: ts)
                if shouldLoveOnLastFM, ProSettings.loveOnFavoriteEnabled() {
                    do {
                        try await lastFMClient.love(track: trackToScrobble, sessionKey: sessionKey)
                        lovedOnLastFM = true
                    } catch {
                        // Non-fatal
                    }
                }
            } catch {
                lastFMError = error
                failedServices.insert(.lastfm)
                logger.warning("Last.fm scrobble failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        if activeServices.contains(.listenbrainz), let userToken = listenBrainzAuth.userToken, !userToken.isEmpty {
            do {
                try await ListenBrainzClient().submitScrobble(
                    track: trackToScrobble,
                    timestamp: Date(timeIntervalSince1970: TimeInterval(ts)),
                    userToken: userToken
                )
            } catch {
                failedServices.insert(.listenbrainz)
                logger.warning("ListenBrainz scrobble failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        let succeededServices = activeServices.subtracting(failedServices)

        if !succeededServices.isEmpty {
            s.scrobbleState = .scrobbled(loved: lovedOnLastFM, queuedServices: failedServices)
            s.scrobbledServices.formUnion(succeededServices)
            lastLiveActivityEventAt = Date()
            await LiveActivityManager.shared.update(
                status: NSLocalizedString("Scrobbled", comment: ""),
                track: s.track,
                lastEventAt: lastLiveActivityEventAt,
                isActivelyScrobbling: true,
                throttleSeconds: 0
            )

            scrobbleLog.record(
                track: trackToScrobble,
                startTimestamp: ts,
                source: .live,
                lovedOnLastFM: lovedOnLastFM,
                allowExactDuplicates: !settings.preventDuplicates
            )
#if os(iOS)
            AppReviewManager.shared.recordSuccessfulScrobble()
#endif
            clearAutoScrobbleBlocker()
            logScrobbleAttemptOutcome(.submitted, session: s)
        }

        if !failedServices.isEmpty {
            let sampleError = lastFMError ?? ListenBrainzClient.ClientError.invalidResponse
            let retryDecision = await enqueueRetryIfNeeded(
                track: trackToScrobble,
                timestamp: ts,
                origin: .live,
                wasAppleMusicFavorite: shouldLoveOnLastFM,
                pendingServices: failedServices,
                dedupeToleranceSeconds: 10,
                preventDuplicates: settings.preventDuplicates,
                after: sampleError
            )

            if succeededServices.isEmpty {
                if retryDecision.shouldRetry {
                    setAutoScrobbleBlocker(.retryableFailure(queued: retryDecision.queued), session: s, threshold: threshold)
                    logScrobbleAttemptOutcome(.retryableFailure(queued: retryDecision.queued), session: s)
                    s.scrobbleState = .failed(queuedForRetry: retryDecision.queued)
                    if retryDecision.queued {
                        s.queuedRetryServices.formUnion(failedServices)
                    }
                } else {
                    let message = sampleError.localizedDescription
                    setAutoScrobbleBlocker(.nonRetryableFailure(message: message), session: s, threshold: threshold)
                    logScrobbleAttemptOutcome(.nonRetryableFailure(message: message), session: s)
                    s.scrobbleState = .failed(queuedForRetry: false, message: message)
                }
            } else {
                s.queuedRetryServices.formUnion(failedServices)
            }
        }

        return s
    }
    func finalizeIfNeeded(transitionAt: Date, now: Date = Date()) async {
        guard let s0 = session else { return }
        var s = s0
        guard !s.hasScrobbled else {
            session = nil
            return
        }

        // Track transitions can happen between ticks (especially near the end of a song). Because play time is
        // credited when it observes playbackTime increasing, the last ~tick interval of play can be missed.
        // Add a small, capped catch-up so high thresholds (e.g., 75% or 90% on macOS) still trigger when the user
        // has genuinely listened through the end.
        if let lastAt = s.lastPlayObservedAt {
            // Clamp transitionAt to [lastAt, now] so wallDelta is never negative.
            // On Mac, the AppleScript observer (2s poll) may have already picked up the new
            // track before the engine tick fires (3s), making transitionAt earlier than lastAt.
            let effectiveTransitionAt = min(max(transitionAt, lastAt), now)
            let wallDelta = effectiveTransitionAt.timeIntervalSince(lastAt)
            if wallDelta > 0 {
                let maxCatchUp = Self.tickIntervalSeconds + 1.0
                s.accumulatedPlaySeconds += min(wallDelta, maxCatchUp)
                if let duration = s.track.durationSeconds, duration > 0 {
                    s.accumulatedPlaySeconds = min(s.accumulatedPlaySeconds, duration)
                }
            }
        }

        // If >= 90% of the track was accumulated, treat it as having cleared any configured
        // threshold. This guards against residual polling gaps on Mac where the
        // last few seconds before a track transition may not be credited in time.
        let settings = TickSettings()
        if let duration = s.track.durationSeconds, duration > 0,
           s.accumulatedPlaySeconds / duration >= 0.90 {
            let threshold = duration * settings.thresholdFraction
            if s.accumulatedPlaySeconds < threshold {
                s.accumulatedPlaySeconds = threshold
            }
        }

        // If the user changed tracks and the app has already hit the threshold, attempt a last scrobble.
        _ = await maybeScrobble(s, settings: settings)
        session = nil
    }

    func submitManualScrobble(artist: String, title: String, album: String?, albumArtist: String?, timestamp: Int, quantity: Int = 1) async throws {
        guard auth.sessionKey != nil || listenBrainzAuth.isConnected else {
            throw ManualScrobbleError.notAuthenticated
        }

        let clampedQuantity = max(1, min(5, quantity))

        let track = try ManualScrobbleValidator.makeTrack(
            artist: artist,
            title: title,
            album: album,
            albumArtist: albumArtist,
            timestamp: timestamp
        ).applyingProScrobblePreferences()

        let items: [(track: Track, startTimestamp: Int)] = (0..<clampedQuantity).map { i in
            (track: track, startTimestamp: timestamp + i)
        }

        var activeServices: Set<ScrobbleService> = []
        if auth.sessionKey != nil { activeServices.insert(.lastfm) }
        if listenBrainzAuth.isConnected { activeServices.insert(.listenbrainz) }

        var failedServices: Set<ScrobbleService> = []
        var lastFMError: Error?

        if activeServices.contains(.lastfm), let sessionKey = auth.sessionKey, let client = try? LastFMClient() {
            do {
                try await client.scrobbleBatch(items: items, sessionKey: sessionKey)
            } catch {
                lastFMError = error
                failedServices.insert(.lastfm)
            }
        }

        if activeServices.contains(.listenbrainz), let userToken = listenBrainzAuth.userToken, !userToken.isEmpty {
            do {
                let listens = items.map { ($0.track, Date(timeIntervalSince1970: TimeInterval($0.startTimestamp))) }
                try await ListenBrainzClient().submitBatch(listens: listens, userToken: userToken)
            } catch {
                failedServices.insert(.listenbrainz)
            }
        }

        let preventDuplicates = ProSettings.preventDuplicateScrobblesEnabled()

        if !activeServices.subtracting(failedServices).isEmpty {
            for item in items {
                scrobbleLog.record(
                    track: item.track,
                    startTimestamp: item.startTimestamp,
                    source: .manual,
                    allowExactDuplicates: !preventDuplicates
                )
            }
        }

        if !failedServices.isEmpty {
            let sampleError = lastFMError ?? ListenBrainzClient.ClientError.invalidResponse
            for item in items {
                _ = await enqueueRetryIfNeeded(
                    track: item.track,
                    timestamp: item.startTimestamp,
                    origin: .manual,
                    pendingServices: failedServices,
                    dedupeToleranceSeconds: 10,
                    preventDuplicates: preventDuplicates,
                    after: sampleError,
                    skipAmbiguousDelivery: true,
                    scheduleBackgroundRetry: false
                )
            }
            if activeServices.subtracting(failedServices).isEmpty {
                throw sampleError
            }
        }
    }
}
