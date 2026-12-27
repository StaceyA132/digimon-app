import SwiftUI

/// Which Digimon to open, and the evolution to play first when you get there by evolving.
struct DigimonRoute: Hashable {
    let id: Int
    var evolution: Evolution?
}

/// The first screen: a partner of the day, then every Digimon in a grid, with search and levels.
struct DigimonListView: View {
    private static let levels = ["Baby I", "Baby II", "Child", "Adult", "Perfect", "Ultimate", "Armor", "Hybrid"]

    @State private var store = DigimonStore()
    @State private var filter = DigimonFilter()
    @State private var loadedFilter: DigimonFilter?
    @State private var partner: DigimonInListResponse?

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 12, alignment: .top)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if filter.name.isEmpty, let partner {
                        NavigationLink(value: DigimonRoute(id: partner.id)) { PartnerCard(digimon: partner) }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16)
                    }
                    levelPicker
                    grid.padding(.horizontal, 16)
                    footer.frame(maxWidth: .infinity)
                }
                .padding(.vertical, 8)
            }
            .background(Theme.shell)
            .overlay {
                if store.digimon.isEmpty && !store.isLoading && !store.failed && !store.hasMore {
                    ContentUnavailableView("No Digimon Found", systemImage: "magnifyingglass", description: Text("Try another name or level."))
                        .environment(\.colorScheme, .dark)
                        .allowsHitTesting(false)
                }
            }
            // The bar shows its own big title, and keeps the plain one for the back button.
            .navigationTitle("Digimon")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { Text("").accessibilityHidden(true) }
                if #available(iOS 26, *) {
                    // Without this the title gets a glass button shape behind it.
                    ToolbarItem(placement: .topBarLeading) { title }.sharedBackgroundVisibility(.hidden)
                } else {
                    ToolbarItem(placement: .topBarLeading) { title }
                }
            }
            .searchable(text: $filter.name, prompt: "Search by name")
            .autocorrectionDisabled()
            .shellNavigationBar(Theme.shell)
            .navigationDestination(for: DigimonRoute.self) { DigimonDetailView(route: $0) }
        }
        .tint(.white)
        .task { partner = await DigimonAPI.partnerOfTheDay() }
        .task(id: filter) {
            // Coming back from a Digimon runs this again, so keep the list if there is one.
            if filter == loadedFilter && !store.digimon.isEmpty { return }
            // Wait for a pause in typing before searching.
            if let loadedFilter, filter.name != loadedFilter.name, !filter.name.isEmpty {
                try? await Task.sleep(for: .milliseconds(350))
                if Task.isCancelled { return }
            }
            loadedFilter = filter
            await store.show(filter)
        }
    }

    private var title: some View {
        Text("Digimon")
            .font(Theme.display(30, relativeTo: .largeTitle))
            .foregroundStyle(.white)
            .fixedSize()
            .accessibilityAddTraits(.isHeader)
    }

    private var levelPicker: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                levelButton("All", level: nil)
                ForEach(Self.levels, id: \.self) { levelButton($0, level: $0) }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }

    private func levelButton(_ title: String, level: String?) -> some View {
        let isOn = filter.level == level
        return Button { filter.level = level } label: {
            Text(title)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(isOn ? Theme.bezel : .white)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(isOn ? Theme.orange : .black.opacity(0.22), in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: 16) {
            ForEach(store.digimon, id: \.id) { digimon in
                NavigationLink(value: DigimonRoute(id: digimon.id)) {
                    DigimonTile(name: digimon.name, imageURL: digimon.image)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder private var footer: some View {
        if store.failed {
            LoadErrorView { await store.loadMore() }
        } else if store.hasMore {
            ProgressView()
                .tint(.white)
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

struct PartnerCard: View {
    let digimon: DigimonInListResponse

    var body: some View {
        VStack(spacing: 10) {
            DigiviceScreen(imageURL: digimon.image, pixel: 8)
                .frame(height: 200)
                .clipShape(.rect(cornerRadius: 12))
                .padding(8)
                .background(Theme.bezel, in: .rect(cornerRadius: 20))
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Partner of the day").font(.system(.subheadline, design: .rounded, weight: .bold))
                    Text(digimon.name).font(Theme.display(24, relativeTo: .title2))
                }
                .foregroundStyle(.white)
                Spacer()
                DigiviceButton(symbol: "arrow.right").frame(width: 50, height: 50)
            }
            .padding(.horizontal, 6)
        }
        .padding(12)
        .background(.black.opacity(0.22), in: .rect(cornerRadius: 28))
        .accessibilityElement(children: .combine)
    }
}

/// A Digimon's picture on a small screen, with its name below.
struct DigimonTile: View {
    let name: String
    let imageURL: String?
    var textColor = Color.white
    var frameColor = Theme.bezel

    var body: some View {
        VStack(spacing: 6) {
            DigiviceScreen(imageURL: imageURL)
                .aspectRatio(1, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 9))
                .padding(6)
                .background(frameColor, in: .rect(cornerRadius: 15))
            Text(name)
                .font(.system(.footnote, design: .rounded, weight: .bold))
                .foregroundStyle(textColor)
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
                .minimumScaleFactor(0.75)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Shown on the colored shell, so it uses light text.
struct LoadErrorView: View {
    let retry: () async -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't load Digimon", systemImage: "wifi.slash")
        } description: {
            Text("Check your internet connection and try again.")
        } actions: {
            Button { Task { await retry() } } label: {
                Text("Try Again").bold().foregroundStyle(Theme.bezel)
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.orange)
        }
        .environment(\.colorScheme, .dark)
    }
}

extension View {
    /// Colors the navigation bar like the shell, with white buttons and clock.
    func shellNavigationBar(_ color: Color) -> some View {
        modifier(ShellNavigationBar(color: color))
    }
}

private struct ShellNavigationBar: ViewModifier {
    let color: Color
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        // The bar is always dark so its buttons are white. That must not change it to the dark mode blue.
        let look = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        content
            .toolbarBackground(Color(UIColor(color).resolvedColor(with: look)), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
