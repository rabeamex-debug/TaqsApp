import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: WeatherViewModel
    @State private var showingCitiesSheet = false

    private var gradientColors: [Color] {
        if let snapshot = viewModel.snapshot {
            return snapshot.condition.backgroundColors(isDay: snapshot.isDay)
        }
        return WeatherCondition.clear.backgroundColors(isDay: true)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.7), value: viewModel.snapshot?.wmoCode)
            .animation(.easeInOut(duration: 0.7), value: viewModel.snapshot?.isDay)

            // Subtle ambient glow circles for depth
            GeometryReader { proxy in
                Circle()
                    .fill(Color.white.opacity(0.10))
                    .frame(width: proxy.size.width * 0.9, height: proxy.size.width * 0.9)
                    .blur(radius: 90)
                    .offset(x: -proxy.size.width * 0.25, y: -proxy.size.height * 0.12)

                Circle()
                    .fill(Color.cyan.opacity(0.08))
                    .frame(width: proxy.size.width * 0.75, height: proxy.size.width * 0.75)
                    .blur(radius: 80)
                    .offset(x: proxy.size.width * 0.45, y: proxy.size.height * 0.55)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                topBar

                if let error = viewModel.errorMessage, viewModel.snapshot != nil {
                    errorBanner(message: error)
                }

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        if let snapshot = viewModel.snapshot {
                            CurrentWeatherHeader(
                                snapshot: snapshot,
                                unit: viewModel.unit
                            )

                            HourlyForecastCard(
                                hourly: snapshot.hourly,
                                timezoneIdentifier: snapshot.timezoneIdentifier,
                                unit: viewModel.unit
                            )

                            DailyForecastCard(
                                daily: snapshot.daily,
                                weekMin: snapshot.weekMinTemp,
                                weekMax: snapshot.weekMaxTemp,
                                timezoneIdentifier: snapshot.timezoneIdentifier,
                                unit: viewModel.unit
                            )

                            WeatherDetailsGrid(
                                snapshot: snapshot,
                                unit: viewModel.unit
                            )

                            footerAttribution
                        } else if viewModel.isLoading {
                            loadingState
                        } else if let error = viewModel.errorMessage {
                            emptyErrorState(message: error)
                        } else {
                            loadingState
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .refreshable {
                    await viewModel.refresh()
                }
            }
        }
        .task {
            await viewModel.loadInitialWeather()
        }
        .sheet(isPresented: $showingCitiesSheet) {
            CitySearchSheet()
                .environmentObject(viewModel)
                .environment(\.layoutDirection, .rightToLeft)
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                showingCitiesSheet = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: viewModel.currentCity.isCurrentLocation ? "location.fill" : "magnifyingglass")
                        .font(.system(size: 14, weight: .semibold))
                    Text(viewModel.currentCity.name)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.16), in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.22), lineWidth: 0.8)
                )
            }

            Spacer()

            Button {
                Task {
                    _ = await viewModel.useCurrentLocation()
                }
            } label: {
                Group {
                    if viewModel.isLocating {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "location.fill")
                            .font(.system(size: 15, weight: .semibold))
                    }
                }
                .foregroundColor(.white)
                .frame(width: 38, height: 38)
                .background(Color.white.opacity(0.16), in: Circle())
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(0.22), lineWidth: 0.8)
                )
            }
            .accessibilityLabel("موقعي الحالي")

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    viewModel.toggleUnit()
                }
            } label: {
                Text(viewModel.unit.shortLabel)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 38)
                    .background(Color.white.opacity(0.16), in: Capsule())
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.22), lineWidth: 0.8)
                    )
            }
            .accessibilityLabel("تبديل وحدة الحرارة")
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    private func errorBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 13))
                .foregroundColor(.yellow)
            Text(message)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(2)
            Spacer()
            Button {
                viewModel.errorMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private var loadingState: some View {
        VStack(spacing: 16) {
            Spacer().frame(height: 120)
            ProgressView()
                .scaleEffect(1.3)
                .tint(.white)
            Text("جارٍ تحميل حالة الطقس...")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.white.opacity(0.9))
            Spacer().frame(height: 120)
        }
        .frame(maxWidth: .infinity)
    }

    private func emptyErrorState(message: String) -> some View {
        VStack(spacing: 16) {
            Spacer().frame(height: 100)
            Image(systemName: "cloud.slash.fill")
                .font(.system(size: 54))
                .foregroundColor(.white.opacity(0.85))
            Text("تعذر جلب بيانات الطقس")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
            Text(message)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Button {
                Task {
                    await viewModel.refresh()
                }
            } label: {
                Label("إعادة المحاولة", systemImage: "arrow.clockwise")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 11)
                    .background(Color.white.opacity(0.22), in: Capsule())
            }
            Spacer().frame(height: 100)
        }
        .frame(maxWidth: .infinity)
    }

    private var footerAttribution: some View {
        VStack(spacing: 4) {
            if let snapshot = viewModel.snapshot {
                Text("آخر تحديث: \(formattedUpdateTime(snapshot.fetchedAt))")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.68))
            }
            Text("البيانات مقدّمة من Open-Meteo")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.55))
        }
        .padding(.top, 6)
    }

    private func formattedUpdateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }
}

// MARK: - Shared Glass Card Style

struct GlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 0.8)
            )
    }
}
