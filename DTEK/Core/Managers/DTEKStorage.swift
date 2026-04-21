//
//  DTEKStorage.swift
//  DTEK
//
//  Created by Vitaliy on 18.11.2025.
//

import Foundation

final class DTEKStorage {
    static let shared = DTEKStorage()

    private let key = "dtek_cache"

    func save(_ data: DTEKResult) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(data) {
            UserDefaults.standard.set(encoded, forKey: key)
        }
    }

    func load() -> DTEKResult? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(DTEKResult.self, from: data)
    }
}
