import Foundation

/// Downloads Digimon from digi-api.com.
enum DigimonAPI {
    static let baseURL = URL(string: "https://digi-api.com/api/v1/digimon")!
    static let pageSize = 60

    static func list(page: Int, name: String, level: String? = nil) async throws -> AllDigimonResponse {
        var query = [
            URLQueryItem(name: "pageSize", value: String(pageSize)),
            URLQueryItem(name: "page", value: String(page))
        ]
        if !name.isEmpty {
            query.append(URLQueryItem(name: "name", value: name))
        }
        if let level {
            query.append(URLQueryItem(name: "level", value: level))
        }
        return try await get(baseURL.appending(queryItems: query))
    }

    static func digimon(id: Int) async throws -> Digimon {
        try await get(baseURL.appending(path: String(id)))
    }

    /// A different well-known Digimon each day. The API uses the Japanese names.
    static func partnerOfTheDay(on date: Date = .now) async -> DigimonInListResponse? {
        let partners = [
            "Agumon", "Gabumon", "Piyomon", "Tentomon", "Palmon", "Gomamon", "Patamon",
            "Tailmon", "V-mon", "Wormmon", "Guilmon", "Terriermon", "Renamon", "Impmon"
        ]
        let day = Calendar.current.dateComponents([.day], from: .distantPast, to: date).day ?? 0
        let name = partners[abs(day) % partners.count]
        let matches = try? await list(page: 0, name: name).content
        return matches?.first { $0.name == name }
    }

    private static func get<T: Decodable>(_ url: URL) async throws -> T {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
