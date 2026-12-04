import SwiftUI

struct ShutdownScheduleView: View {
    private enum Day {
        case today
        case tomorrow
    }

    @StateObject private var viewModel = ShutdownScheduleVM()
    @State private var day: Day = .today
    @State private var reload = 0

    let target: ScheduleTarget

    var body: some View {
        List {
            Section {
                identity
            }

            switch viewModel.state {
            case .loading:
                ProgressView("Завантажуємо графік…")
            case .unavailable:
                Label("Для цієї адреси чергу не знайдено.", systemImage: "mappin.slash")
                retryButton
            case .error(let message):
                Label(message, systemImage: "exclamationmark.circle")
                retryButton
            case .schedule(_, let data, _):
                Section {
                    Picker("День", selection: $day) {
                        Text("Сьогодні").tag(Day.today)
                        Text("Завтра").tag(Day.tomorrow)
                    }
                    .pickerStyle(.segmented)
                    .padding(.vertical, 4)
                }
                let hours = (day == .today ? data?.today : data?.tomorrow) ?? []
                if hours.isEmpty {
                    Label("На цей день графік ще не опубліковано.", systemImage: "calendar.badge.clock")
                        .foregroundStyle(.secondary)
                } else {
                    timeline(PowerInterval.from(hours: hours))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Графік")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    reload += 1
                } label: {
                    Label("Оновити графік", systemImage: "arrow.clockwise")
                }
                .disabled(isLoading)
            }
        }
        .task(id: reload) { await viewModel.load(target) }
    }

    private var isLoading: Bool {
        if case .loading = viewModel.state { return true }
        return false
    }

    private var retryButton: some View {
        Button("Повторити") { reload += 1 }
    }

    @ViewBuilder
    private var identity: some View {
        switch target {
        case .address(let address):
            identityRow(address.streetAddress, icon: "mappin.circle.fill") {
                Text(address.city.value)
                if case .schedule(let group, _, let confirmed) = viewModel.state {
                    let number = DTEKGroup.number(for: group)
                    Text(confirmed ? "Черга \(number)" : "Остання відома черга \(number)")
                }
            }
        case .group(let group):
            identityRow("Черга \(DTEKGroup.number(for: group))", icon: "bolt.circle.fill") {
                Text("ДТЕК Дніпровські електромережі")
            }
        }
    }

    private func identityRow<Subtitle: View>(
        _ title: String,
        icon: String,
        @ViewBuilder subtitle: () -> Subtitle
    ) -> some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: icon)
                .font(.largeTitle)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.blue)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title3.bold())
                subtitle()
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }

    private func timeline(_ intervals: [PowerInterval]) -> some View {
        Section("Розклад на добу") {
            ForEach(intervals) { interval in
                Label {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(time(interval.start)) – \(time(interval.end))")
                            .font(.headline.monospacedDigit())
                        Text(interval.isOff ? "Без світла" : "Зі світлом")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: interval.isOff ? "bolt.slash.circle.fill" : "bolt.circle.fill")
                        .foregroundStyle(interval.isOff ? .orange : .blue)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func time(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
}
