import SwiftUI

struct CitySearchSheet: View {
    @EnvironmentObject private var viewModel: WeatherViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var isQueryActive: Bool {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
    }

    var body: some View {
        NavigationStack {
            List {
                // Current location action
                Section {
                    Button {
                        Task {
                            let success = await viewModel.useCurrentLocation()
                            if success {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.cyan)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("استخدام موقعي الحالي")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.primary)
                                Text("تحديث الطقس تلقائياً حسب GPS")
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if viewModel.isLocating {
                                ProgressView()
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // Live search results
                if isQueryActive {
                    Section("نتائج البحث") {
                        if viewModel.isSearching {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text("جارٍ البحث...")
                                    .foregroundColor(.secondary)
                            }
                        } else if let searchError = viewModel.searchError {
                            Text(searchError)
                                .font(.system(size: 14))
                                .foregroundColor(.red)
                        } else if viewModel.searchResults.isEmpty {
                            Text("لم يتم العثور على مدن مطابقة.")
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(viewModel.searchResults) { city in
                                cityRow(city, showSelectedMark: city.id == viewModel.currentCity.id)
                            }
                        }
                    }
                } else {
                    // Saved cities
                    Section("المدن المحفوظة") {
                        ForEach(viewModel.savedCities) { city in
                            cityRow(city, showSelectedMark: city.id == viewModel.currentCity.id)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    if viewModel.savedCities.count > 1 {
                                        Button(role: .destructive) {
                                            viewModel.removeCity(city)
                                        } label: {
                                            Label("حذف", systemImage: "trash")
                                        }
                                    }
                                }
                        }
                    }

                    // Quick suggestions
                    Section("مدن مقترحة") {
                        ForEach(SavedCity.suggestedCities.filter { suggested in
                            !viewModel.savedCities.contains(where: { $0.id == suggested.id || $0.name == suggested.name })
                        }) { city in
                            cityRow(city, showSelectedMark: false)
                        }
                    }
                }

                // Preferences
                Section("الوحدة") {
                    Picker("وحدة درجة الحرارة", selection: $viewModel.unit) {
                        Text("مئوية (°C)").tag(TemperatureUnit.celsius)
                        Text("فهرنهايت (°F)").tag(TemperatureUnit.fahrenheit)
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("المدن")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "ابحث عن مدينة (عربي أو إنجليزي)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إغلاق") {
                        dismiss()
                    }
                }
            }
            .task(id: searchText) {
                let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard query.count >= 2 else {
                    viewModel.clearSearch()
                    return
                }
                do {
                    try await Task.sleep(nanoseconds: 350_000_000)
                } catch {
                    return
                }
                await viewModel.search(query: query)
            }
        }
    }

    private func cityRow(_ city: SavedCity, showSelectedMark: Bool) -> some View {
        Button {
            Task {
                await viewModel.selectCity(city)
                dismiss()
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: city.isCurrentLocation ? "location.circle.fill" : "building.2.fill")
                    .font(.system(size: 16))
                    .foregroundColor(city.isCurrentLocation ? .cyan : .secondary)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(city.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)

                    if !city.subtitle.isEmpty {
                        Text(city.subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                if showSelectedMark {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.vertical, 3)
        }
    }
}
