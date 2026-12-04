import SwiftUI

struct AddressFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var city: AddressOption?
    @State private var street: AddressOption?
    @State private var house: AddressOption?

    let onSave: (SavedAddress) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        AddressSearchView(search: .cities) { option in
                            if option != city {
                                city = option
                                street = nil
                                house = nil
                            }
                        }
                    } label: {
                        addressField("Населений пункт", value: city?.value, icon: "building.2")
                    }

                    if let city {
                        NavigationLink {
                            AddressSearchView(search: .streets(cityID: city.id)) { option in
                                if option != street {
                                    street = option
                                    house = nil
                                }
                            }
                        } label: {
                            addressField("Вулиця", value: street?.value, icon: "signpost.right")
                        }
                    } else {
                        addressField("Вулиця", value: nil, icon: "signpost.right")
                            .foregroundStyle(.secondary)
                    }

                    if let city, let street {
                        NavigationLink {
                            AddressSearchView(search: .houses(cityID: city.id, streetID: street.id)) { option in
                                house = option
                            }
                        } label: {
                            addressField("Номер будинку", value: house?.value, icon: "house")
                        }
                    } else {
                        addressField("Номер будинку", value: nil, icon: "house")
                            .foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("Вводьте назви українською та вибирайте з підказок.")
                }
            }
            .navigationTitle("Нова адреса")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зберегти", action: save)
                        .disabled(city == nil || street == nil || house == nil)
                }
            }
        }
    }

    private func addressField(_ title: String, value: String?, icon: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                if let value {
                    Text(value)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: icon)
        }
        .accessibilityElement(children: .combine)
    }

    private func save() {
        guard let city, let street, let house else { return }
        onSave(SavedAddress(city: city, street: street, house: house, group: nil))
    }
}

private struct AddressSearchView: View {
    private struct Request: Equatable {
        let query: String
        let attempt: Int
    }

    private enum State {
        case waiting
        case loading
        case results([AddressOption])
        case error
    }

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var attempt = 0
    @State private var state: State = .waiting

    let search: OutageDirectory.Search
    let onPick: (AddressOption) -> Void

    private let directory = OutageDirectory()

    var body: some View {
        let request = Request(query: query.trimmingCharacters(in: .whitespacesAndNewlines), attempt: attempt)

        List {
            switch state {
            case .waiting:
                if minimumQueryLength > 0 {
                    Label("Введіть щонайменше 2 символи.", systemImage: "magnifyingglass")
                        .foregroundStyle(.secondary)
                }
            case .loading:
                ProgressView("Шукаємо…")
            case .results(let options):
                if options.isEmpty {
                    Label("За цим запитом нічого не знайдено.", systemImage: "magnifyingglass")
                        .foregroundStyle(.secondary)
                }
                ForEach(options) { option in
                    Button {
                        onPick(option)
                        dismiss()
                    } label: {
                        Text(option.value)
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                }
            case .error:
                Label("Не вдалося завантажити підказки.", systemImage: "exclamationmark.circle")
                Button("Повторити") { attempt += 1 }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: prompt)
        .autocorrectionDisabled()
        .task(id: request) { await load(query: request.query) }
    }

    private var title: String {
        switch search {
        case .cities: return "Населений пункт"
        case .streets: return "Вулиця"
        case .houses: return "Номер будинку"
        }
    }

    private var prompt: String {
        switch search {
        case .cities: return "Назва населеного пункту"
        case .streets: return "Назва вулиці"
        case .houses: return "Номер будинку"
        }
    }

    private var minimumQueryLength: Int {
        switch search {
        case .cities, .streets: return 2
        case .houses: return 0
        }
    }

    private func load(query: String) async {
        guard query.count >= minimumQueryLength else {
            state = .waiting
            return
        }

        state = .loading
        do {
            if !query.isEmpty {
                try await Task.sleep(nanoseconds: 250_000_000)
            }
            let options = try await directory.suggestions(for: search, query: query)
            try Task.checkCancellation()
            state = .results(options)
        } catch {
            if !Task.isCancelled { state = .error }
        }
    }
}
