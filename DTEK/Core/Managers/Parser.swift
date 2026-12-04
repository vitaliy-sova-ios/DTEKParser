//
//  Parser.swift
//  DTEK
//
//  Created by Vitaliy on 16.11.2025.
//

import Foundation
import SwiftSoup

enum ParserError: LocalizedError {
    case invalidData
    case unavailable

    var errorDescription: String? {
        switch self {
        case .invalidData:
            return "Не вдалося прочитати графік ДТЕК."
        case .unavailable:
            return "Не вдалося завантажити графік ДТЕК. Спробуйте ще раз."
        }
    }
}

final class Parser {
    private struct MirrorResponse: Decodable {
        struct UpdateStatus: Decodable {
            let ok: Bool
        }

        let fact: DTEKModel
        let lastUpdateStatus: UpdateStatus
    }

    private static let sourceURL = URL(string: "https://www.dtek-dnem.com.ua/ua/shutdowns")!
    private static let mirrorURL = URL(string: "https://raw.githubusercontent.com/Baskerville42/outage-data-ua/main/data/dnipro.json")!

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func getDTEKData() async throws -> [String: DTEKResult] {
        let model: DTEKModel
        do {
            let html = try await download(Self.sourceURL)
            model = try Self.parsePage(html)
        } catch {
            try Task.checkCancellation()
            let json = try await download(Self.mirrorURL)
            let snapshot = try JSONDecoder().decode(MirrorResponse.self, from: json)
            guard snapshot.lastUpdateStatus.ok else { throw ParserError.unavailable }
            model = snapshot.fact
        }
        return model.schedules(on: Date())
    }

    private func download(_ url: URL) async throws -> Data {
        let request = URLRequest(url: url, timeoutInterval: 12)
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse,
              (200..<300).contains(response.statusCode) else {
            throw ParserError.unavailable
        }
        return data
    }

    private static func parsePage(_ html: Data) throws -> DTEKModel {
        guard let html = String(data: html, encoding: .utf8) else { throw ParserError.invalidData }
        let document = try SwiftSoup.parse(html)
        for script in try document.getElementsByTag("script") {
            let source = script.data()
            guard let assignment = source.range(
                of: #"\bDisconSchedule\s*\.\s*fact\s*=\s*(?=\{)"#,
                options: .regularExpression
            ), let json = jsonObject(in: source[assignment.upperBound...]) else { continue }
            if let model = try? JSONDecoder().decode(DTEKModel.self, from: json) {
                return model
            }
        }
        throw ParserError.invalidData
    }

    private static func jsonObject(in source: Substring) -> Data? {
        var depth = 0
        var inString = false
        var escaped = false

        for index in source.indices {
            let character = source[index]
            if inString {
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == "\"" {
                    inString = false
                }
            } else {
                switch character {
                case "\"":
                    inString = true
                case "{":
                    depth += 1
                case "}":
                    depth -= 1
                    if depth == 0 {
                        return Data(source[...index].utf8)
                    }
                default:
                    break
                }
            }
        }
        return nil
    }
}
