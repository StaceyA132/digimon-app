import SwiftUI

/// Which Digimon to open, and the picture it evolves from when you get there by an evolution.
struct DigimonRoute: Hashable {
    let id: Int
    var previousImageURL: String?
}

/// The first screen: every Digimon in a grid, with search.
struct DigimonListView: View {
    @State private var store = DigimonStore()
    @State private var searchText = ""

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 12, alignment: .top)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(store.digimon, id: \.id) { digimon in
                        NavigationLink(value: DigimonRoute(id: digimon.id)) {
                            DigimonTile(digimon: digimon)
                        }
                        .buttonStyle(.plain)
                    }
                }
                footer
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .background(Theme.shell)
            .overlay {
                if store.digimon.isEmpty && !store.isLoading && !store.failed && !store.hasMore {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .navigationTitle("Digimon")
            .searchable(text: $searchText, prompt: "Search by name")
            .autocorrectionDisabled()
            .navigationDestination(for: DigimonRoute.self) {
                DigimonDetailView(id: $0.id, previousImageURL: $0.previousImageURL)
            }
        }
        .tint(Theme.blue)
        .task(id: searchText) {
            // Coming back from a Digimon runs this again, so keep the list if there is one.
            if searchText == loadedSearch && !store.digimon.isEmpty { return }
            // Wait for a pause in typing before searching.
            if !searchText.isEmpty {
                try? await Task.sleep(for: .milliseconds(350))
                if Task.isCancelled { return }
            }
            loadedSearch = searchText
            await store.search(searchText)
        }
    }

    @State private var loadedSearch = ""

    @ViewBuilder private var footer: some View {
        if store.failed {
            LoadErrorView { await store.loadMore() }
        } else if store.hasMore {
            ProgressView()
                .padding(32)
                // A new id for each page makes this load again when it is still on screen.
                .id(store.digimon.count)
                .onAppear {
                    guard !store.digimon.isEmpty else { return }
                    Task { await store.loadMore() }
                }
        }
    }
}

struct DigimonTile: View {
    let digimon: DigimonInListResponse

    var body: some View {
        VStack(spacing: 8) {
            DigiviceScreen(imageURL: digimon.image)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 10))
                .padding(6)
                .background(Theme.bezel, in: .rect(cornerRadius: 16))
            Text(digimon.name)
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .accessibilityElement(children: .combine)
    }
}

struct LoadErrorView: View {
    let retry: () async -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't load Digimon", systemImage: "wifi.slash")
        } description: {
            Text("Check your internet connection and try again.")
        } actions: {
            Button("Try Again") {
                Task { await retry() }
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
