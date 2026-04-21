//
//  DataModel.swift
//  DTEK
//
//  Created by Vitaliy on 17.11.2025.
//

import Foundation

struct DTEKModel: Codable {
    var data: [String: GroupModel]
    var update: String
    var today: Int

    enum CodingKeys: String, CodingKey {
        case data = "data"
        case update = "update"
        case today = "today"
    }
}

struct GroupModel: Codable {
    var gpv11: [String: Datum]
    var gpv12: [String: Datum]
    var gpv21: [String: Datum]
    var gpv22: [String: Datum]
    var gpv31: [String: Datum]
    var gpv32: [String: Datum]
    var gpv41: [String: Datum]
    var gpv42: [String: Datum]
    var gpv51: [String: Datum]
    var gpv52: [String: Datum]
    var gpv61: [String: Datum]
    var gpv62: [String: Datum]

    enum CodingKeys: String, CodingKey {
        case gpv11 = "GPV1.1"
        case gpv12 = "GPV1.2"
        case gpv21 = "GPV2.1"
        case gpv22 = "GPV2.2"
        case gpv31 = "GPV3.1"
        case gpv32 = "GPV3.2"
        case gpv41 = "GPV4.1"
        case gpv42 = "GPV4.2"
        case gpv51 = "GPV5.1"
        case gpv52 = "GPV5.2"
        case gpv61 = "GPV6.1"
        case gpv62 = "GPV6.2"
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
