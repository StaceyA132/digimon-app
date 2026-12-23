import Foundation

/// Downloads Digimon from digi-api.com.
enum DigimonAPI {
    static let baseURL = URL(string: "https://digi-api.com/api/v1/digimon")!
    static let pageSize = 60

    static func list(page: Int, name: String) async throws -> AllDigimonResponse {
        var query = [
            URLQueryItem(name: "pageSize", value: String(pageSize)),
            URLQueryItem(name: "page", value: String(page))
        ]
        if !name.isEmpty {
            query.append(URLQueryItem(name: "name", value: name))
        }
        return try await get(baseURL.appending(queryItems: query))
    }

    static func digimon(id: Int) async throws -> Digimon {
        try await get(baseURL.appending(path: String(id)))
    }

    private static func get<T: Decodable>(_ url: URL) async throws -> T {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
