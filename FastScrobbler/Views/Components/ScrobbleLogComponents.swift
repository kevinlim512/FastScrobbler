import SwiftUI

struct GroupedRecentScrobbleEntry: Identifiable {
    let representativeEntry: ScrobbleLogStore.Entry
    let count: Int
    let memberIDs: [UUID]

    var id: UUID {
        representativeEntry.id
    }
}

struct ConsecutivePlayCountBadge: View {
    let count: Int

    var body: some View {
        Text("x\(count)")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Color.secondary.opacity(0.15))
            .clipShape(Capsule())
    }
}

func groupedRecentScrobbleEntries(
    _ entries: [ScrobbleLogStore.Entry],
    limit: Int = ScrobbleLogStore.Limits.defaultDisplayLimit
) -> [GroupedRecentScrobbleEntry] {
    let groups = ConsecutivePlayGrouper.groups(
        from: entries,
        shouldGroup: { _ in true },
        dedupeKey: { "\($0.source.rawValue):\($0.track.dedupeKey)" },
        memberID: \.id
    )
    .prefix(max(0, limit))

    return groups.map {
        GroupedRecentScrobbleEntry(
            representativeEntry: $0.representative,
            count: $0.count,
            memberIDs: $0.memberIDs
        )
    }
}

func groupedListeningHistoryReviewEntries(
    _ entries: [ListeningHistoryReviewStore.Entry]
) -> [GroupedListeningHistoryReviewEntry] {
    ConsecutivePlayGrouper.groups(
        from: entries,
        shouldGroup: { _ in true },
        dedupeKey: { "\($0.origin.rawValue):\($0.track.dedupeKey)" },
        memberID: \.id
    )
    .map {
        GroupedListeningHistoryReviewEntry(
            representativeEntry: $0.representative,
            count: $0.count,
            memberIDs: $0.memberIDs
        )
    }
}

struct ScrobbleLogRowView: View {
    let entry: ScrobbleLogStore.Entry
    let consecutivePlayCount: Int
    let isLast: Bool
    let engine: ScrobbleEngine

    var body: some View {
        rowContent
        .frame(maxWidth: .infinity, alignment: .leading)
        // Suppress inherited list animations so new scrobble rows appear instantly rather than sliding in.
        .transaction { $0.animation = nil }
        .contentShape(Rectangle())
        .contextMenu {
            Button {
                Task {
                    try? await engine.submitManualScrobble(
                        artist: entry.track.artist,
                        title: entry.track.title,
                        album: entry.track.album,
                        albumArtist: entry.track.albumArtist,
                        timestamp: Int(Date().timeIntervalSince1970)
                    )
                }
            } label: {
                Label("Scrobble Again", systemImage: "arrow.clockwise")
            }
        } preview: {
            rowContent
            .padding()
        }

        if !isLast {
            Divider()
        }
    }

    private var rowContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .top, spacing: 8) {
                    Text(entry.track.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if consecutivePlayCount > 1 {
                        ConsecutivePlayCountBadge(count: consecutivePlayCount)
                    }
                }

                HStack(spacing: 6) {
                    Text(entry.track.artist)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.primary.opacity(0.82))
                        .multilineTextAlignment(.leading)
                    if entry.track.artist.isEmpty || entry.track.title.isEmpty {
                        Text("Error")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .foregroundStyle(.white)
                            .background(Color.orange)
                            .clipShape(Capsule())
                    }
                }

                if let album = entry.track.album, !album.isEmpty {
                    Text(album)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
            }

            HStack(spacing: 8) {
                RelativeScrobbleTimeView(date: displayDate(for: entry))
                if entry.lovedOnLastFM == true {
                    Text("Loved")
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .foregroundStyle(.white)
                        .background(Color.accentColor)
                        .clipShape(Capsule())
                }
                if entry.source != .live {
                    sourceBadge(entry.source)
                }
                Spacer()
            }
            .padding(.top, 2)
            .font(.caption)
            .foregroundStyle(.primary)
        }
    }

    private func sourceLabel(_ source: ScrobbleLogStore.Source) -> String {
        switch source {
        case .live: return ""
        case .backlog: return NSLocalizedString("Backlog", comment: "")
        case .playbackHistory: return NSLocalizedString("Listening History", comment: "")
        case .recentlyPlayed: return NSLocalizedString("Recently Played API", comment: "")
        case .manual: return NSLocalizedString("Manual", comment: "")
        }
    }

    private func sourceBadgeBackground(_ source: ScrobbleLogStore.Source) -> Color {
        switch source {
        case .recentlyPlayed:
            return recentTracksBadgeBackground
        case .live, .backlog, .playbackHistory, .manual:
            return Color.secondary.opacity(0.15)
        }
    }

    private func sourceBadgeForeground(_ source: ScrobbleLogStore.Source) -> Color {
        switch source {
        case .recentlyPlayed:
            return recentTracksBadgeForeground
        case .live, .backlog, .playbackHistory, .manual:
            return .primary
        }
    }

    private var recentTracksBadgeBackground: Color {
        Color(
            UIColor { traits in
                if traits.userInterfaceStyle == .dark {
                    return UIColor(red: 0.20, green: 0.40, blue: 0.68, alpha: 1.0)
                }
                return UIColor(red: 0.82, green: 0.92, blue: 1.0, alpha: 1.0)
            }
        )
    }

    private var recentTracksBadgeForeground: Color {
        Color(
            UIColor { traits in
                if traits.userInterfaceStyle == .dark {
                    return .white
                }
                return UIColor(red: 0.00, green: 0.29, blue: 0.56, alpha: 1.0)
            }
        )
    }

    @ViewBuilder
    private func sourceBadge(_ source: ScrobbleLogStore.Source) -> some View {
        Text(sourceLabel(source))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .foregroundStyle(sourceBadgeForeground(source))
            .background {
                Capsule(style: .continuous)
                    .fill(sourceBadgeBackground(source))
            }
            .compositingGroup()
    }

    private func displayDate(for entry: ScrobbleLogStore.Entry) -> Date {
        if entry.source == .playbackHistory || entry.source == .recentlyPlayed {
            return Date(timeIntervalSince1970: TimeInterval(entry.startTimestamp))
        }
        return entry.scrobbledAt
    }

}

struct TrackPlaybackProgressView: View {
    let track: Track
    let engine: ScrobbleEngine
    let formatTime: (TimeInterval) -> String
    var overridePlayedSeconds: TimeInterval? = nil

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let duration = track.durationSeconds ?? 0
            let playedSeconds = overridePlayedSeconds ?? engine.liveDisplayedPlayedSeconds(for: track)
            let progress = duration > 0 ? min(playedSeconds / duration, 1.0) : 0

            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(height: 6)
                        Capsule()
                            .fill(Color.primary.opacity(0.8))
                            .frame(width: geo.size.width * progress, height: 6)
                        let thresholdX = geo.size.width * ProSettings.scrobbleThresholdFraction()
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color.accentColor.opacity(0.7))
                            .frame(width: 3, height: 10)
                            .offset(x: thresholdX - 1.5)
                    }
                }
                .frame(height: 6)
                HStack {
                    Text(formatTime(playedSeconds))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(formatTime(duration))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct RelativeScrobbleTimeView: View {
    let date: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Text(RelativeScrobbleTimeFormatter.string(from: date, to: context.date))
        }
    }
}

