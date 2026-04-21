//
//  ShutdownScheduleVM.swift
//  DTEK
//
//  Created by Vitaliy on 18.11.2025.
//

import Foundation
import Combine
import SwiftSoup

class ShutdownScheduleVM: ObservableObject {
    
    @Published var dataLoaded: Bool = false
    @Published var error: String?
    
    private let parser = Parser()
    private var today: [Datum]?
    private var tomorrow: [Datum]?
    
    init() {
        loadData()
    }
    
    func getData(_ selection: Int) -> [Datum]? {
        if selection == 0 {
            return today
        } else {
            return tomorrow
        }
    }
    
    func loadData() {
        error = nil
        dataLoaded = false
        today = nil
        tomorrow = nil
        Task { [weak self] in
            guard let self else { return }
            do {
                let result = try await self.parser.getDTEKData()
                self.today = result.today
                self.tomorrow = result.tomorrow
                self.dataLoaded = true
                if let today, let tomorrow {
                    DTEKStorage().save(DTEKResult(today: today, tomorrow: tomorrow))
                }
                
            } catch let parserError {
                self.error = parserError.localizedDescription
            }
        }
    }
}

