import Foundation

// Wrapped Party: friends compare their years round by round (web docs/wrapped.md).
// Every call answers { "party": Party } or { "error" }.

struct WrappedParty: Decodable, Equatable {
    var code = ""
    var year = 0
    var link: String?
    var status = "lobby"
    var round = -1
    var total = 0
    var isHost = false
    var you = ""
    var members: [WrappedPartyMember] = []
    var rounds: [WrappedPartyRound] = []
    var standings: [WrappedPartyStanding] = []

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        code = c.str("code").uppercased(); year = c.int("year")
        link = c.strOrNil("link").flatMap { $0.isEmpty ? nil : $0 }
        status = c.str("status", "lobby").lowercased(); round = c.int("round", -1); total = max(0, c.int("total"))
        isHost = c.bool("isHost"); you = c.str("you")
        members = c.list("members", WrappedPartyMember.self).filter { !$0.id.isEmpty }
        rounds = c.list("rounds", WrappedPartyRound.self)
        standings = c.list("standings", WrappedPartyStanding.self).sorted { $0.wins > $1.wins }
    }

    var isLobby: Bool { status != "playing" && status != "finished" }
    var isFinished: Bool { status == "finished" }
    var current: WrappedPartyRound? { rounds.indices.contains(round) ? rounds[round] : rounds.last }
    var isLastRound: Bool { total > 0 ? round >= total - 1 : false }

    func member(_ id: String) -> WrappedPartyMember? { members.first { $0.id == id } }
}

struct WrappedPartyMember: Decodable, Equatable {
    var id = ""
    var name = ""
    var avatar = ""

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        id = c.str("id"); name = c.str("name"); avatar = c.str("avatar")
    }
}

struct WrappedPartyRound: Decodable, Equatable {
    var key = ""
    var title = ""
    var unit = ""
    var results: [WrappedPartyResult] = []
    var winnerId: String?
    var line: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        key = c.str("key"); title = c.str("title"); unit = c.str("unit")
        results = c.list("results", WrappedPartyResult.self).filter { !$0.memberId.isEmpty }
        winnerId = c.strOrNil("winnerId").flatMap { $0.isEmpty ? nil : $0 }
        line = c.strOrNil("line").flatMap { $0.isEmpty ? nil : $0 }
    }
}

struct WrappedPartyResult: Decodable, Equatable {
    var memberId = ""
    var value: Double = 0
    var label = ""

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        memberId = c.str("memberId"); value = c.double("value"); label = c.str("label")
        if !value.isFinite { value = 0 }
    }
}

struct WrappedPartyStanding: Decodable, Equatable {
    var memberId = ""
    var wins = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        memberId = c.str("memberId"); wins = c.int("wins")
    }
}

private struct WrappedPartyEnvelope: Decodable {
    var party: WrappedParty?
    var error: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        party = c.obj("party", WrappedParty.self); error = c.strOrNil("error")
    }
}

extension API {
    private func party(_ path: String, method: String = "POST", body: Any? = [String: String]()) async throws -> WrappedParty {
        let d = try await data(request(path, method: method, body: method == "GET" ? nil : body))
        let e = try JSONDecoder().decode(WrappedPartyEnvelope.self, from: d)
        guard let p = e.party, !p.code.isEmpty else { throw APIError(status: 0, message: e.error ?? "That party could not be found") }
        return p
    }

    private static func partyCode(_ code: String) -> String {
        String(code.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(6))
    }

    func hostWrappedParty(year: Int) async throws -> WrappedParty { try await party("wrapped/party", body: ["year": year]) }
    func wrappedParty(_ code: String) async throws -> WrappedParty { try await party("wrapped/party/\(API.partyCode(code))", method: "GET") }
    func joinWrappedParty(_ code: String) async throws -> WrappedParty { try await party("wrapped/party/\(API.partyCode(code))/join") }
    func startWrappedParty(_ code: String) async throws -> WrappedParty { try await party("wrapped/party/\(API.partyCode(code))/start") }
    func nextWrappedRound(_ code: String) async throws -> WrappedParty { try await party("wrapped/party/\(API.partyCode(code))/next") }
    func leaveWrappedParty(_ code: String) async { try? await sendVoid("wrapped/party/\(API.partyCode(code))/leave") }
}
