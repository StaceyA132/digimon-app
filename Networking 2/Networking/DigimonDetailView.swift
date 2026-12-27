import SwiftUI

/// The page for one Digimon.
struct DigimonDetailView: View {
    let id: Int
    let previousImageURL: String?

    @State private var digimon: Digimon?
    @State private var failed = false
    @State private var showsJapanese = false
    @State private var isRevealed = false
    @State private var move: SkillMove?

    var body: some View {
        ScrollViewReader { scroller in
            page(scroller)
        }
    }

    private func page(_ scroller: ScrollViewProxy) -> some View {
        ScrollView {
            if let digimon {
                VStack(alignment: .leading, spacing: 28) {
                    header(digimon).id("top")
                    description(digimon)
                    evolutions("Evolves from", digimon.priorEvolutions, of: digimon)
                    evolutions("Evolves to", digimon.nextEvolutions, of: digimon)
                    skills(digimon) { skill in
                        withAnimation(.easeOut(duration: 0.3)) { scroller.scrollTo("top", anchor: .top) }
                        Task {
                            // Let the picture scroll into view first.
                            try? await Task.sleep(for: .seconds(0.35))
                            let element = SkillElement(name: skill.displayName, description: skill.description)
                            move = SkillMove(name: skill.displayName, element: element, number: (move?.number ?? 0) + 1)
                        }
                    }
                }
                .padding(.vertical, 12)
            } else if failed {
                LoadErrorView { await load() }
            } else {
                ProgressView().padding(80).frame(maxWidth: .infinity)
            }
        }
        .contentMargins(.horizontal, 20, for: .scrollContent)
        .background(Theme.shell)
        .navigationTitle(digimon?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .task { if digimon == nil { await load() } }
    }

    private func load() async {
        failed = false
        do {
            digimon = try await DigimonAPI.digimon(id: id)
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }

    // MARK: - Sections

    private func header(_ digimon: Digimon) -> some View {
        let attribute = digimon.attributes?.first?.attribute
        let facts = [digimon.levels?.first?.level, digimon.types?.first?.type]
            .compactMap { $0 }.filter { !$0.isEmpty }
        return VStack(alignment: .leading, spacing: 16) {
            DigimonStage(
                imageURL: digimon.images?.first?.href,
                previousImageURL: previousImageURL,
                move: move,
                isRevealed: $isRevealed
            )
            VStack(alignment: .leading, spacing: 6) {
                Text(digimon.name)
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                Text(facts.isEmpty ? "Unknown level" : facts.joined(separator: ", "))
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(Theme.muted)
                if let attribute, !attribute.isEmpty {
                    Label(attribute, systemImage: "shield.fill")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .foregroundStyle(Theme.color(forAttribute: attribute))
                }
            }
            .opacity(isRevealed ? 1 : 0)
        }
    }

    @ViewBuilder private func description(_ digimon: Digimon) -> some View {
        let english = digimon.description(in: "en")
        let japanese = digimon.description(in: "ja")
        VStack(alignment: .leading, spacing: 12) {
            if english != nil && japanese != nil {
                Picker("Language", selection: $showsJapanese) {
                    Text("English").tag(false)
                    Text("日本語").tag(true)
                }
                .pickerStyle(.segmented)
            }
            Text((showsJapanese ? japanese : english) ?? english ?? japanese ?? "No description available.")
                .foregroundStyle(Theme.ink)
                .lineSpacing(4)
                .textSelection(.enabled)
        }
    }

    @ViewBuilder private func evolutions(_ title: String, _ list: [MiniDigi]?, of digimon: Digimon) -> some View {
        if let list, !list.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title)
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 12) {
                        ForEach(Array(list.enumerated()), id: \.offset) { _, evolution in
                            if let id = evolution.id {
                                let route = DigimonRoute(id: id, previousImageURL: digimon.images?.first?.href)
                                NavigationLink(value: route) { EvolutionTile(evolution: evolution) }
                                    .buttonStyle(.plain)
                            } else {
                                EvolutionTile(evolution: evolution)
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
            }
        }
    }

    @ViewBuilder private func skills(_ digimon: Digimon, use: @escaping (DigiSkill) -> Void) -> some View {
        if let skills = digimon.skills, !skills.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle("Skills")
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(skills.enumerated()), id: \.offset) { _, skill in
                        Button { use(skill) } label: { SkillRow(skill: skill) }
                            .buttonStyle(.plain)
                            .accessibilityHint("Shows the Digimon using this skill")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Theme.panel, in: .rect(cornerRadius: 16))
            }
        }
    }
}

struct SectionTitle: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.system(.title2, design: .rounded, weight: .bold))
            .foregroundStyle(Theme.ink)
            .accessibilityAddTraits(.isHeader)
    }
}

struct EvolutionTile: View {
    let evolution: MiniDigi

    var body: some View {
        VStack(spacing: 6) {
            DigiviceScreen(imageURL: evolution.image)
                .frame(width: 92, height: 92)
                .clipShape(.rect(cornerRadius: 10))
                .padding(5)
                .background(Theme.bezel, in: .rect(cornerRadius: 15))
            Text(evolution.digimon ?? "Unknown")
                .font(.system(.footnote, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                // The first tile sets the row's height, so every tile keeps room for two lines.
                .lineLimit(2, reservesSpace: true)
        }
        .frame(width: 102)
        .accessibilityElement(children: .combine)
    }
}

struct SkillRow: View {
    let skill: DigiSkill

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.displayName)
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(Theme.ink)
                if let text = skill.description, !text.isEmpty {
                    Text(text).font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "bolt.fill").foregroundStyle(Theme.orange)
        }
        .contentShape(.rect)
    }
}
