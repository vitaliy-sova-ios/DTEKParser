import Foundation
import Combine

@MainActor
final class ShutdownScheduleVM: ObservableObject {
    enum State {
        case loading
        case unavailable
        case schedule(group: String, data: DTEKResult?, groupConfirmed: Bool)
        case error(String)
    }

    @Published private(set) var state: State = .loading

    private let parser = Parser()
    private let directory: OutageDirectory
    private let storage: DTEKStorage

    convenience init() {
        self.init(directory: OutageDirectory(), storage: .shared)
    }

    init(directory: OutageDirectory, storage: DTEKStorage) {
        self.directory = directory
        self.storage = storage
    }

    func load(_ target: ScheduleTarget) async {
        state = .loading
        let group: String
        let groupConfirmed: Bool
        switch target {
        case .group(let id):
            group = id
            groupConfirmed = true
        case .address(let targetAddress):
            let address = storage.addresses.first { $0.id == targetAddress.id } ?? targetAddress
            do {
                let resolved = try await directory.resolve(address)
                try Task.checkCancellation()
                if let resolved, let confirmedGroup = resolved.group {
                    storage.update(resolved)
                    group = confirmedGroup
                    groupConfirmed = true
                } else if let savedGroup = address.group {
                    group = savedGroup
                    groupConfirmed = false
                } else {
                    state = .unavailable
                    return
                }
            } catch {
                guard !Task.isCancelled else { return }
                guard let savedGroup = address.group else {
                    state = .error("Не вдалося визначити чергу за адресою.")
                    return
                }
                group = savedGroup
                groupConfirmed = false
            }
        }

        do {
            let schedule = try await parser.getDTEKData()[group]
            try Task.checkCancellation()
            if let schedule {
                storage.save(schedule, for: group)
            }
            state = .schedule(group: group, data: schedule, groupConfirmed: groupConfirmed)
        } catch {
            if !Task.isCancelled {
                state = .error("Не вдалося завантажити графік відключень.")
            }
        }
    }
}
