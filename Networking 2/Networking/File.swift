//
//  File.swift
//  Networking
//
//

import Foundation

// The API leaves some details empty for some Digimon, so everything that can be
// missing is optional (?). One gap then no longer stops the whole screen loading.
struct Digimon: Codable {
    var id: Int
    var name: String
    var xAntibody: Bool?
    var releaseDate: String?
    var images: [DigiImage]?
    var levels: [DigiLevel]?
    var types: [DigiType]?
    var attributes: [DigiAttribute]?
    var fields: [DigiField]?
    var descriptions: [DigiDesc]?
    var skills: [DigiSkill]?
    var priorEvolutions: [MiniDigi]?
    var nextEvolutions: [MiniDigi]?
}

struct DigiImage:Codable {
    var href: String?
    var transparent: Bool?
}

struct DigiLevel:Codable  {
    var id: Int
    var level: String?
}
struct DigiType:Codable  {
    var id: Int
    var type: String?
}

struct DigiAttribute:Codable  {
    var id: Int
    var attribute: String?
}

struct DigiField:Codable  {
    var id: Int
    var field: String?
    var image: String?
}

struct DigiDesc:Codable  {
    var origin: String?
    var language: String?
    var description: String?
}

struct DigiSkill:Codable  {
    var id: Int
    var skill: String?
    var translation: String?
    var description: String?
}

struct MiniDigi:Codable  {
    var id: Int?
    var digimon: String?
    var condition: String?
    var image: String?
    var url: String?
}

struct AllDigimonResponse: Codable {
    var pageable: DigiListPageable?
    var content: [DigimonInListResponse]?
}

struct DigimonInListResponse:Codable {
    var id: Int
    var name: String
    var href: String?
    var image: String?
}

struct DigiListPageable:Codable {
    var currentPage: Int?
    var elementsOnPage: Int?
    var totalElements: Int?
    var totalPages: Int?
    var previousPage: String?
    var nextPage: String?
}

extension Digimon {
    /// Matches on the start of the code, because the API writes "en_us" and "jap".
    /// Some descriptions are empty text, which counts as not having one.
    func description(in language: String) -> String? {
        let match = descriptions?.first { $0.language?.lowercased().hasPrefix(language) == true }
        guard let text = match?.description, !text.isEmpty else { return nil }
        return text
    }
}

extension DigiSkill {
    var displayName: String {
        if let translation, !translation.isEmpty { return translation }
        return skill ?? "Unknown skill"
    }
}
