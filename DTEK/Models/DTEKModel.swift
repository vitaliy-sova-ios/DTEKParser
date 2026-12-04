//
//  DataModel.swift
//  DTEK
//
//  Created by Vitaliy on 17.11.2025.
//

import Foundation

struct DTEKModel: Decodable {
    private typealias Day = [String: [String: String]]

    private let data: [String: Day]

    private enum CodingKeys: String, CodingKey {
        case data
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let array = try? container.nestedUnkeyedContainer(forKey: .data), array.isAtEnd {
            data = [:]
        } else {
            data = try container.decode([String: Day].self, forKey: .data)
        }
    }

    func schedules(on date: Date) -> [String: DTEKResult] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv") ?? TimeZone(identifier: "Europe/Kiev")!
        let today = calendar.startOfDay(for: date)
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return [:] }

        let todayGroups = groups(on: today)
        let tomorrowGroups = groups(on: tomorrow)
        var result: [String: DTEKResult] = [:]
        for group in Set(todayGroups.keys).union(tomorrowGroups.keys) {
            result[group] = DTEKResult(today: todayGroups[group] ?? [], tomorrow: tomorrowGroups[group] ?? [])
        }
        return result
    }

    private func groups(on day: Date) -> [String: [Datum]] {
        let key = String(Int(day.timeIntervalSince1970))
        return data[key]?.compactMapValues { slots in
            let hours = (1...24).compactMap { hour in
                slots[String(hour)].flatMap(Datum.init(rawValue:))
            }
            return hours.count == 24 ? hours : nil
        } ?? [:]
    }
}

enum Datum: String, Codable {
    case first = "first"
    case no = "no"
    case second = "second"
    case yes = "yes"
}

struct DTEKResult: Codable, Equatable {
    let today: [Datum]
    let tomorrow: [Datum]
}

struct PowerInterval: Identifiable, Equatable {
    let start: Int
    let end: Int
    let isOff: Bool

    var id: Int { start }

    static func from(hours: [Datum]) -> [PowerInterval] {
        let halfHours = hours.flatMap { hour in
            switch hour {
            case .first: return [true, false]
            case .no: return [true, true]
            case .second: return [false, true]
            case .yes: return [false, false]
            }
        }
        guard let first = halfHours.first else { return [] }

        var intervals: [PowerInterval] = []
        var start = 0
        var isOff = first
        for index in halfHours.indices.dropFirst() where halfHours[index] != isOff {
            intervals.append(PowerInterval(start: start, end: index * 30, isOff: isOff))
            start = index * 30
            isOff = halfHours[index]
        }
        intervals.append(PowerInterval(start: start, end: halfHours.count * 30, isOff: isOff))
        return intervals
    }
}
