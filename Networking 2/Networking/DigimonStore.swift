import Foundation
import Observation

/// What the list is showing: a search, a level, or both.
struct DigimonFilter: Hashable {
    var name = ""
    var level: String?
}

/// Keeps the list of Digimon, and loads the next page as you scroll.
@MainActor
@Observable
final class DigimonStore {
    private(set) var digimon: [DigimonInListResponse] = []
    private(set) var isLoading = false
    private(set) var failed = false

    private var filter = DigimonFilter()
    private var nextPage = 0
    private(set) var hasMore = true

    /// Starts the list again with a new search or level.
    func show(_ newFilter: DigimonFilter) async {
        filter = newFilter
        nextPage = 0
        hasMore = true
        digimon = []
        failed = false
        isLoading = false
        await loadMore()
    }

    func loadMore() async {
        guard !isLoading, hasMore else { return }
        isLoading = true
        failed = false
        let searched = filter
        let page = nextPage
        do {
            let response = try await DigimonAPI.list(
                page: page,
                name: searched.name.trimmingCharacters(in: .whitespaces),
                level: searched.level
            )
            // A newer search may have started while this one was loading.
            guard searched == filter, page == nextPage, !Task.isCancelled else { return }
            let known = Set(digimon.map(\.id))
            digimon += (response.content ?? []).filter { !known.contains($0.id) }
            // The API's totalPages can leave out the last page, but its nextPage link is empty only at the end.
            hasMore = response.pageable?.nextPage?.isEmpty == false
            nextPage += 1
        } catch {
            guard searched == filter, page == nextPage, !Task.isCancelled else { return }
            failed = true
        }
        isLoading = false
    }
}
