import SwiftUI

struct ScheduleHomeView: View {
    private enum Sheet: String, Identifiable {
        case address
        case group

        var id: String { rawValue }
    }

    @State private var path: [ScheduleTarget]
    @State private var addresses: [SavedAddress]
    @State private var selectedGroup: String?
    @State private var sheet: Sheet?

    private let storage: DTEKStorage

    init(storage: DTEKStorage = .shared) {
        self.storage = storage
        _path = State(initialValue: storage.initialTarget.map { [$0] } ?? [])
        _addresses = State(initialValue: storage.addresses)
        _selectedGroup = State(initialValue: storage.selectedGroup)
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if addresses.isEmpty && selectedGroup == nil {
                    welcome
                }

                if !addresses.isEmpty {
                    Section("Збережені адреси") {
                        ForEach(addresses) { address in
                            NavigationLink(value: ScheduleTarget.address(address)) {
                                Label {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(address.streetAddress)
                                        Text(address.city.value)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                } icon: {
                                    Image(systemName: "mappin.circle.fill")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                        .onDelete(perform: removeAddresses)
                    }
                }

                if let selectedGroup {
                    Section("Збережена черга") {
                        NavigationLink(value: ScheduleTarget.group(selectedGroup)) {
                            Label("Черга \(DTEKGroup.number(for: selectedGroup))", systemImage: "bolt.circle")
                        }
                    }
                }

                Section {
                    Button {
                        sheet = .address
                    } label: {
                        Label("Додати адресу", systemImage: "mappin.and.ellipse")
                    }
                    Button {
                        sheet = .group
                    } label: {
                        Label(selectedGroup == nil ? "Обрати чергу" : "Змінити чергу", systemImage: "list.bullet")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Відключення")
            .navigationDestination(for: ScheduleTarget.self) { target in
                ShutdownScheduleView(target: target)
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .address:
                AddressFormView(onSave: saveAddress)
            case .group:
                GroupPickerView(selectedGroup: selectedGroup, onSelect: selectGroup)
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 12) {
            Image(systemName: "bolt.circle.fill")
                .font(.system(size: 54))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.blue)
                .accessibilityHidden(true)
            Text("Додайте адресу або оберіть свою чергу.")
                .font(.title3.weight(.semibold))
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func saveAddress(_ address: SavedAddress) {
        let saved = storage.add(address)
        addresses = storage.addresses
        sheet = nil
        path = [.address(saved)]
    }

    private func selectGroup(_ group: String) {
        storage.selectedGroup = group
        selectedGroup = group
        sheet = nil
        path = [.group(group)]
    }

    private func removeAddresses(at offsets: IndexSet) {
        storage.removeAddresses(withIDs: Set(offsets.map { addresses[$0].id }))
        addresses = storage.addresses
    }
}

private struct GroupPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var groups: [String] = []
    @State private var isLoading = true
    @State private var hasError = false

    let selectedGroup: String?
    let onSelect: (String) -> Void

    var body: some View {
        NavigationStack {
            List {
                if isLoading {
                    ProgressView("Завантажуємо черги…")
                } else if hasError {
                    Label("Не вдалося завантажити черги.", systemImage: "exclamationmark.circle")
                    Button("Повторити") { Task { await loadGroups() } }
                } else if groups.isEmpty {
                    Label("Список черг поки недоступний.", systemImage: "list.bullet")
                    Button("Оновити") { Task { await loadGroups() } }
                } else {
                    ForEach(groups, id: \.self) { group in
                        Button {
                            onSelect(group)
                        } label: {
                            HStack {
                                Text("Черга \(DTEKGroup.number(for: group))")
                                    .foregroundStyle(.primary)
                                Spacer()
                                if group == selectedGroup {
                                    Image(systemName: "checkmark")
                                        .accessibilityLabel("Вибрана черга")
                                }
                            }
                            .contentShape(Rectangle())
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Оберіть чергу")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрити") { dismiss() }
                }
            }
        }
        .task { await loadGroups() }
    }

    private func loadGroups() async {
        isLoading = true
        defer { isLoading = false }
        do {
            var listed: [String]
            do {
                listed = try await OutageDirectory().groups()
            } catch {
                try Task.checkCancellation()
                listed = []
            }
            if listed.isEmpty {
                listed = Array(try await Parser().getDTEKData().keys)
            }
            try Task.checkCancellation()
            groups = listed.sorted { $0.compare($1, options: .numeric) == .orderedAscending }
            hasError = false
        } catch {
            if !Task.isCancelled { hasError = true }
        }
    }
}

#Preview {
    ScheduleHomeView()
}
