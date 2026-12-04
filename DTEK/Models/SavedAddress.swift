import Foundation

struct AddressOption: Codable, Hashable, Identifiable {
    let id: Int
    let value: String
}

struct SavedAddress: Codable, Hashable, Identifiable {
    let city: AddressOption
    let street: AddressOption
    let house: AddressOption
    var group: String?
    var localID: String? = UUID().uuidString

    var id: String { localID ?? "\(city.id)/\(street.id)/\(house.id)" }
    var streetAddress: String { "\(street.value), \(house.value)" }
}

enum ScheduleTarget: Hashable {
    case address(SavedAddress)
    case group(String)
}

enum DTEKGroup {
    static func number(for id: String) -> String {
        id.hasPrefix("GPV") ? String(id.dropFirst(3)) : id
    }
}
