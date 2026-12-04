//
//  DTEKStorage.swift
//  DTEK
//
//  Created by Vitaliy on 18.11.2025.
//

import Foundation

final class DTEKStorage {
    static let shared = DTEKStorage()

    private static let legacyGroup = "GPV1.2"
    private let cacheKey = "dtek_cache"
    private let groupKey = "dtek_group"
    private let addressKey = "dtek_addresses"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var selectedGroup: String? {
        get { defaults.string(forKey: groupKey) }
        set { defaults.set(newValue, forKey: groupKey) }
    }

    private(set) var addresses: [SavedAddress] {
        get {
            guard let data = defaults.data(forKey: addressKey) else { return [] }
            return (try? JSONDecoder().decode([SavedAddress].self, from: data)) ?? []
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: addressKey)
            }
        }
    }

    var initialTarget: ScheduleTarget? {
        let saved = addresses
        switch saved.count {
        case 0: return selectedGroup.map(ScheduleTarget.group)
        case 1: return .address(saved[0])
        default: return nil
        }
    }

    var trackedGroups: Set<String> {
        var groups = Set(addresses.compactMap(\.group))
        if let selectedGroup { groups.insert(selectedGroup) }
        return groups
    }

    func add(_ address: SavedAddress) -> SavedAddress {
        var saved = addresses
        if let existing = saved.first(where: {
            $0.city == address.city && $0.street == address.street && $0.house == address.house
        }) { return existing }
        saved.append(address)
        addresses = saved
        return address
    }

    func removeAddresses(withIDs ids: Set<String>) {
        addresses = addresses.filter { !ids.contains($0.id) }
    }

    func update(_ address: SavedAddress) {
        var saved = addresses
        guard let index = saved.firstIndex(where: { $0.id == address.id }), saved[index] != address else { return }
        saved[index] = address
        addresses = saved
    }

    func save(_ data: DTEKResult, for group: String) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(data) {
            defaults.set(encoded, forKey: key(for: group))
        }
    }

    func load(for group: String) -> DTEKResult? {
        guard let data = defaults.data(forKey: key(for: group)) else { return nil }
        return try? JSONDecoder().decode(DTEKResult.self, from: data)
    }

    private func key(for group: String) -> String {
        group == Self.legacyGroup ? cacheKey : "\(cacheKey).\(group)"
    }
}
