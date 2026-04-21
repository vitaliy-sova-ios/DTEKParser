//
//  Parser.swift
//  DTEK
//
//  Created by Vitaliy on 16.11.2025.
//

import Foundation
import SwiftSoup

enum ParserError: LocalizedError {
    case parceError
    case wrapped(Error)
    
    var underlying: Error? {
        if case .wrapped(let err) = self { return err }
        return nil
    }
    
    var errorDescription: String? {
        switch self {
        case .parceError:
            return "Помилка парсера\nнекоректні дані"
 
        case .wrapped(let error):
            return "Wrapped: \(error.localizedDescription)"
        }
    }
}

class Parser {
    
    private var data: DTEKModel?
    private var error: String?
    
    private var today: [Datum] {
        if let data, let group = data.data["\(data.today)"]?.gpv12 {
            var array: [Datum] = []
            for i in 1...24 {
                if let value = group["\(i)"] {
                    array.append(value)
                }
            }
            return array
        } else {
            return []
        }
    }
    
    private var tomorrow: [Datum] {
        
        var tempData = data
        tempData?.data.removeValue(forKey: "\(data?.today ?? 0)")
        
        if let group = tempData?.data.first?.value.gpv12 {
            var array: [Datum] = []
            for i in 1...24 {
                if let value = group["\(i)"] {
                    array.append(value)
                }
            }
            return array
        } else {
            return []
        }
    }
    
    init() {
    }
    
    func getDTEKData() async throws -> (today: [Datum]?, tomorrow: [Datum]?) {
        do {
            data = try await loadData()
            return (today, tomorrow)
        } catch let error as ParserError {
            throw error
        } catch {
            throw ParserError.wrapped(error)
        }
    }
    
    private func loadData() async throws -> DTEKModel? {
        do {
            let data = try await URLSession.shared.data(from: URL(string: "https://www.dtek-dnem.com.ua/ua/shutdowns")!)
            if let string = String(data: data.0, encoding: .utf8) {
                
                let document = try SwiftSoup.parse(string)
                
                for i in try document.getElementsByTag("script") {
                    if let value = try? i.html(), value.contains("DisconSchedule.fact") {
                        
                        if let range = value.range(of: "DisconSchedule.fact =") {
                            
                            let sufix = String( value[value.index(range.upperBound, offsetBy: 1)...] )
                            
                            if let data = sufix.data(using: .utf8) {
                                
                                let model = try JSONDecoder().decode(DTEKModel.self, from: data)
                                
                                return model
                            }
                        }
                        
                    }
                }
            }
            
        } catch let error {
            throw ParserError.wrapped(error)
        }
        throw ParserError.parceError
    }
}
