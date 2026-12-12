import SwiftUI

struct GroupedListeningHistoryReviewEntry: Identifiable {
    let representativeEntry: ListeningHistoryReviewStore.Entry
    let count: Int
    let memberIDs: [UUID]

    var id: UUID {
        representativeEntry.id
    }
}

struct ListeningHistoryReviewView: View {
    var onSubmitted: (() -> Void)? = nil

    private let deleteButtonHeight: CGFloat = 40
    private let submitButtonHeight = ContentView.listeningHistoryConfirmationButtonHeight

    @EnvironmentObject private var auth: LastFMAuthManager
    @EnvironmentObject private var listenBrainzAuth: ListenBrainzAuthManager
    @EnvironmentObject private var scrobbleLog: ScrobbleLogStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var reviewStore = ListeningHistoryReviewStore.shared

    @State private var selectedIDs: Set<UUID> = []
    @State private var isSubmitting = false
    @State private var now = Date()

    private var entries: [ListeningHistoryReviewStore.Entry] {
        reviewStore.pendingEntries()
    }

    private var groupedEntries: [GroupedListeningHistoryReviewEntry] {
        groupedListeningHistoryReviewEntries(entries)
    }

    private var selectedEntryIDs: Set<UUID> {
        Set(entries.map(\.id)).intersection(selectedIDs)
    }

    private var selectedEntryCount: Int {
        selectedEntryIDs.count
    }

    private var isSelectingEntries: Bool {
        selectedEntryCount > 0
    }

    private var allSelected: Bool {
        !entries.isEmpty && selectedEntryCount == entries.count
    }

    private var showingCloseButton: Bool {
        !isSelectingEntries
    }

    private var topLeadingTitle: String {
        return allSelected
            ? NSLocalizedString("Deselect All", comment: "")
            : NSLocalizedString("Select All", comment: "")
    }

    private var navigationTitle: String {
        showingCloseButton ? NSLocalizedString("Listening History", comment: "") : ""
    }

    private var deleteButtonTitle: String {
        if isSelectingEntries {
            return String(
                format: NSLocalizedString("Delete Selected (%lld)", comment: ""),
                selectedEntryCount
            )
        }
        return NSLocalizedString("Delete Selected", comment: "")
    }

    private var submitButtonTitle: String {
        if isSelectingEntries {
            return String(
                format: NSLocalizedString("Submit Selected (%lld)", comment: ""),
                selectedEntryCount
            )
        }
        return NSLocalizedString("Submit All", comment: "")
    }

    private var canDelete: Bool {
        isSelectingEntries && !isSubmitting
    }

    private var canSubmit: Bool {
        (auth.sessionKey != nil || listenBrainzAuth.isConnected) && !entries.isEmpty && !isSubmitting
    }

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    VStack(spacing: 18) {
                        Text("No pending plays from Listening History.")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(18)
                } else {
                    List {
                        ForEach(groupedEntries) { entry in
                            let isSelected = ConsecutivePlayGrouper.isFullySelected(
                                memberIDs: entry.memberIDs,
                                selectedIDs: selectedIDs
                            )
                            Button {
                                toggleSelection(for: entry.memberIDs)
                            } label: {
                                HStack(alignment: .center, spacing: 12) {
                                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(isSelected ? Color.accentColor : .secondary)

                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack(alignment: .top, spacing: 8) {
                                            Text("\(entry.representativeEntry.track.artist) — \(entry.representativeEntry.track.title)")
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.primary)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                            if entry.count > 1 {
                                                ConsecutivePlayCountBadge(count: entry.count)
                                            }
                                        }
                                        if let album = entry.representativeEntry.track.album, !album.isEmpty {
                                            Text(album)
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                        }
                                        HStack(spacing: 8) {
                                            Text(RelativeScrobbleTimeFormatter.string(from: entry.representativeEntry.playedAt, to: now))
                                            if let sourceLabel = visibleSourceLabel(for: entry.representativeEntry.origin) {
                                                Text(sourceLabel)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 2)
                                                    .background(Color.secondary.opacity(0.15))
                                                    .clipShape(Capsule())
                                            }
                                        }
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        handleTopLeadingTap()
                    } label: {
                        if showingCloseButton {
                            IOSCloseButtonLabel(style: .plain)
                        } else {
                            Text(topLeadingTitle)
                        }
                    }
                    .accessibilityLabel(showingCloseButton ? NSLocalizedString("Close", comment: "") : topLeadingTitle)
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 10) {
                    Button {
                        handleDeleteTapped()
                    } label: {
                        Text(deleteButtonTitle)
                            .font(.body.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: deleteButtonHeight)
                    }
                    .buttonStyle(.bordered)
                    .pillButtonBorder()
                    .tint(Color.accentColor)
                    .disabled(!canDelete)

                    Button {
                        Task { await submitPendingItems() }
                    } label: {
                        HStack {
                            Spacer()
                            if isSubmitting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text(submitButtonTitle)
                                    .font(.body.weight(.semibold))
                            }
                            Spacer()
                        }
                        .frame(minHeight: submitButtonHeight)
                    }
                    .buttonStyle(.borderedProminent)
                    .pillButtonBorder()
                    .disabled(!canSubmit)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
            }
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { date in
            now = date
        }
        .onValueChange(of: entries.map(\.id)) { ids in
            let validIDs = Set(ids)
            selectedIDs = selectedIDs.intersection(validIDs)
        }
    }

    private func handleTopLeadingTap() {
        if !isSelectingEntries {
            dismiss()
        } else if allSelected {
            selectedIDs.removeAll()
        } else {
            selectedIDs = Set(entries.map(\.id))
        }
    }

    private func handleDeleteTapped() {
        reviewStore.remove(ids: selectedEntryIDs)
        selectedIDs.removeAll()
    }

    private func toggleSelection(for ids: [UUID]) {
        selectedIDs = ConsecutivePlayGrouper.toggleSelection(for: ids, in: selectedIDs)
    }

    private func visibleSourceLabel(for origin: ScrobbleBacklog.Origin) -> String? {
        switch origin {
        case .playbackHistory:
            return nil
        case .recentlyPlayed:
            return NSLocalizedString("Recently Played API", comment: "")
        case .live:
            return NSLocalizedString("Live", comment: "")
        case .manual:
            return NSLocalizedString("Manual", comment: "")
        }
    }

    @MainActor
    private func submitPendingItems() async {
        guard canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }

        let submissionIDs = isSelectingEntries ? selectedEntryIDs : nil
        _ = await AppModel.shared.submitPendingListeningHistoryReviewItems(ids: submissionIDs)
        scrobbleLog.reload()
        onSubmitted?()
        selectedIDs.removeAll()

        if reviewStore.pendingEntries().isEmpty {
            dismiss()
        }
    }
}

extension AppTheme {
    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system:
            return nil
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }
}


struct IsEmbeddedInTabKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    var isEmbeddedInTab: Bool {
        get { self[IsEmbeddedInTabKey.self] }
        set { self[IsEmbeddedInTabKey.self] = newValue }
    }
}
