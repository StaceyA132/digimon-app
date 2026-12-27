import SwiftUI

/// The page for one Digimon. The whole page takes the color of its attribute.
struct DigimonDetailView: View {
    let route: DigimonRoute

    @State private var digimon: Digimon?
    @State private var failed = false
    @State private var showsJapanese = false
    @State private var isEvolving: Bool

    init(route: DigimonRoute) {
        self.route = route
        _isEvolving = State(initialValue: route.evolution != nil)
    }

    private var shell: Color {
        Theme.shell(forAttribute: digimon?.attributes?.first?.attribute)
    }

    var body: some View {
        ScrollView {
            if let digimon {
                VStack(spacing: 24) {
                    header(digimon).padding(.horizontal, 20)
                    sheet(digimon)
                }
                .padding(.top, 4)
            } else if failed {
                LoadErrorView { await load() }.padding(.top, 60)
            } else {
                ProgressView().tint(.white).padding(80).frame(maxWidth: .infinity)
            }
        }
        .background(shell)
        .navigationTitle(digimon?.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .principal) { Text("").accessibilityHidden(true) } }
        .shellNavigationBar(shell)
        .toolbar(isEvolving ? .hidden : .visible, for: .navigationBar)
        .overlay {
            if isEvolving, let evolution = route.evolution {
                EvolutionScene(evolution: evolution) {
                    withAnimation(.easeOut(duration: 0.4)) { isEvolving = false }
                }
                .transition(.opacity)
            }
        }
        .task { if digimon == nil { await load() } }
    }

    private func load() async {
        failed = false
        do {
            let loaded = try await DigimonAPI.digimon(id: route.id)
            withAnimation(.easeOut(duration: 0.3)) { digimon = loaded }
        } catch {
            if !Task.isCancelled { failed = true }
        }
    }

    // MARK: - On the shell

    private func header(_ digimon: Digimon) -> some View {
        let facts = [digimon.levels?.first?.level, digimon.types?.first?.type, digimon.attributes?.first?.attribute]
            .compactMap { $0 }.filter { !$0.isEmpty }
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(digimon.name)
                    .font(Theme.display(38, relativeTo: .largeTitle))
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                    .accessibilityAddTraits(.isHeader)
                Text(facts.isEmpty ? "Unknown level" : facts.joined(separator: ", "))
                    .font(.system(.body, design: .rounded, weight: .bold))
            }
            .foregroundStyle(.white)
            DigimonStage(imageURL: digimon.images?.first?.href)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - On the sheet

    private func sheet(_ digimon: Digimon) -> some View {
        VStack(alignment: .leading, spacing: 28) {
            description(digimon).padding(.horizontal, 20)
            EvolutionLine(digimon: digimon)
            skills(digimon).padding(.horizontal, 20)
        }
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            // Reaches far below the page, so the shell never shows under the sheet.
            UnevenRoundedRectangle(topLeadingRadius: 30, topTrailingRadius: 30)
                .fill(Theme.sheet)
                .padding(.bottom, -1000)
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

    @ViewBuilder private func skills(_ digimon: Digimon) -> some View {
        if let skills = digimon.skills, !skills.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle("Skills")
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(Array(skills.enumerated()), id: \.offset) { _, skill in
                        SkillRow(skill: skill)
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
            .font(Theme.display(21, relativeTo: .title2))
            .foregroundStyle(Theme.ink)
            .accessibilityAddTraits(.isHeader)
    }
}

/// One row that runs from what a Digimon was, through itself, to what it can become.
struct EvolutionLine: View {
    let digimon: Digimon

    var body: some View {
        let before = digimon.priorEvolutions ?? []
        let after = digimon.nextEvolutions ?? []
        if !before.isEmpty || !after.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    SectionTitle("Evolution line")
                    Text("Earlier forms are on the left, later forms on the right. Tap one to evolve.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 20)
                ScrollViewReader { scroller in
                    ScrollView(.horizontal) {
                        LazyHStack(alignment: .top, spacing: 10) {
                            ForEach(Array(before.enumerated()), id: \.offset) { index, evolution in
                                tile(evolution).id("before \(index)")
                            }
                            if !before.isEmpty { arrow }
                            DigimonTile(
                                name: digimon.name, imageURL: digimon.images?.first?.href,
                                textColor: Theme.ink, frameColor: Theme.orange
                            )
                            .frame(width: 96)
                            .id("now")
                            if !after.isEmpty { arrow }
                            ForEach(Array(after.enumerated()), id: \.offset) { index, evolution in
                                tile(evolution).id("after \(index)")
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .scrollIndicators(.hidden)
                    .onAppear { scroller.scrollTo("now", anchor: .center) }
                }
            }
        }
    }

    private var arrow: some View {
        Image(systemName: "arrowtriangle.right.fill")
            .foregroundStyle(Theme.orange)
            .frame(height: 96)
            .accessibilityHidden(true)
    }

    @ViewBuilder private func tile(_ next: MiniDigi) -> some View {
        let name = next.digimon ?? "Unknown"
        let tile = DigimonTile(name: name, imageURL: next.image, textColor: Theme.ink).frame(width: 96)
        if let id = next.id {
            NavigationLink(value: DigimonRoute(id: id, evolution: Evolution(
                fromName: digimon.name, fromImageURL: digimon.images?.first?.href,
                toName: name, toImageURL: next.image
            ))) { tile }
                .buttonStyle(.plain)
        } else {
            tile
        }
    }
}

struct SkillRow: View {
    let skill: DigiSkill

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(skill.displayName)
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(Theme.ink)
            if let text = skill.description, !text.isEmpty {
                Text(text).font(.subheadline).foregroundStyle(Theme.muted)
            }
        }
    }
}
