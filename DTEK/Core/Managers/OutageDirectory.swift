import Foundation

final class OutageDirectory {
    enum Search {
        case cities
        case streets(cityID: Int)
        case houses(cityID: Int, streetID: Int)
    }

    private struct GroupCatalog: Decodable {
        struct Operator: Decodable {
            let groups: [String: Group]
        }

        struct Group: Decodable {}

        let dsos: [String: Operator]
    }

    private struct AddressGroup: Decodable {
        private enum CodingKeys: String, CodingKey {
            case group
            case subgroup
        }

        let id: String?

        init(from decoder: Decoder) throws {
            let value = try decoder.singleValueContainer()
            if let group = try? value.decode(Int.self) {
                id = group > 0 ? "GPV\(group).0" : nil
            } else if let group = try? value.decode(String.self) {
                let parts = group.split(separator: ".", omittingEmptySubsequences: false)
                if let first = parts.first, let number = Int(first), number > 0,
                   let subgroup = parts.count == 1 ? 0 : Int(parts[1]), parts.count <= 2, subgroup >= 0 {
                    id = "GPV\(number).\(subgroup)"
                } else {
                    id = nil
                }
            } else {
                let fields = try decoder.container(keyedBy: CodingKeys.self)
                let group = try fields.decodeIfPresent(Int.self, forKey: .group)
                let subgroup = try fields.decodeIfPresent(Int.self, forKey: .subgroup) ?? 0
                id = group.flatMap { $0 > 0 && subgroup >= 0 ? "GPV\($0).\(subgroup)" : nil }
            }
        }
    }

    private static let baseURL = URL(string: "https://app.yasno.ua/api/blackout-service/public/shutdowns")!
    private static let region = "3"
    private static let operatorID = "301"

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func suggestions(for search: Search, query: String) async throws -> [AddressOption] {
        let endpoint: String
        var parameters = [URLQueryItem(name: "query", value: query)]
        switch search {
        case .cities:
            endpoint = "cities"
        case .streets(let cityID):
            endpoint = "streets"
            parameters.append(URLQueryItem(name: "cityId", value: String(cityID)))
        case .houses(let cityID, let streetID):
            endpoint = "houses"
            parameters.append(URLQueryItem(name: "cityId", value: String(cityID)))
            parameters.append(URLQueryItem(name: "streetId", value: String(streetID)))
        }
        let data = try await request("addresses/v2/\(endpoint)", parameters: parameters)
        return try JSONDecoder().decode([AddressOption].self, from: data)
    }

    func resolve(_ address: SavedAddress) async throws -> SavedAddress? {
        guard let city = try await match(address.city, in: .cities),
              let street = try await match(address.street, in: .streets(cityID: city.id)),
              let house = try await match(address.house, in: .houses(cityID: city.id, streetID: street.id)),
              let group = try await group(cityID: city.id, streetID: street.id, houseID: house.id) else {
            return nil
        }
        return SavedAddress(city: city, street: street, house: house, group: group, localID: address.id)
    }

    private func match(_ saved: AddressOption, in search: Search) async throws -> AddressOption? {
        let matches = try await suggestions(for: search, query: saved.value).filter {
            $0.value.caseInsensitiveCompare(saved.value) == .orderedSame
        }
        if matches.count == 1 { return matches[0] }
        return matches.first { $0.id == saved.id }
    }

    private func group(cityID: Int, streetID: Int, houseID: Int) async throws -> String? {
        let parameters = [
            URLQueryItem(name: "cityId", value: String(cityID)),
            URLQueryItem(name: "streetId", value: String(streetID)),
            URLQueryItem(name: "houseId", value: String(houseID))
        ]
        do {
            let data = try await request("addresses/v2/group", parameters: parameters)
            guard !data.isEmpty else { return nil }
            return try JSONDecoder().decode(AddressGroup?.self, from: data)?.id
        } catch let error as HTTPError where error.status == 404 {
            return nil
        }
    }

    func groups() async throws -> [String] {
        let data = try await request("probable-outages")
        let catalog = try JSONDecoder().decode([String: GroupCatalog].self, from: data)
        guard let groups = catalog[Self.region]?.dsos[Self.operatorID]?.groups else { return [] }
        return groups.keys.map { "GPV\($0)" }
    }

    private struct HTTPError: Error {
        let status: Int
    }

    private func request(_ endpoint: String, parameters: [URLQueryItem] = []) async throws -> Data {
        var url = URLComponents(url: Self.baseURL.appendingPathComponent(endpoint), resolvingAgainstBaseURL: false)!
        url.queryItems = [
            URLQueryItem(name: "regionId", value: Self.region),
            URLQueryItem(name: "dsoId", value: Self.operatorID)
        ] + parameters

        let request = URLRequest(url: url.url!, timeoutInterval: 12)
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200..<300).contains(response.statusCode) else {
            throw HTTPError(status: response.statusCode)
        }
        return data
    }
}
