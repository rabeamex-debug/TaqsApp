import SwiftUI

struct DailyForecastCard: View {
    let daily: [DailyPoint]
    let weekMin: Double
    let weekMax: Double
    let timezoneIdentifier: String
    let unit: TemperatureUnit

    private var dayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.timeZone = TimeZone(identifier: timezoneIdentifier) ?? TimeZone.current
        formatter.dateFormat = "EEEE"
        return formatter
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .font(.system(size: 12, weight: .semibold))
                    Text("توقعات 7 أيام")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.8))

                ForEach(Array(daily.enumerated()), id: \.element.id) { index, day in
                    if index > 0 || !daily.isEmpty {
                        Divider()
                            .background(Color.white.opacity(0.16))
                    }

                    HStack(spacing: 10) {
                        Text(index == 0 ? "اليوم" : dayFormatter.string(from: day.date))
                            .font(.system(size: 15, weight: index == 0 ? .bold : .medium))
                            .foregroundColor(.white)
                            .frame(width: 72, alignment: .leading)
                            .lineLimit(1)

                        VStack(spacing: 2) {
                            Image(systemName: day.condition.sfSymbol(isDay: true))
                                .renderingMode(.original)
                                .font(.system(size: 19))
                            if day.precipitationProbability >= 15 {
                                Text("\(day.precipitationProbability)%")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(Color(red: 0.56, green: 0.86, blue: 1.0))
                            }
                        }
                        .frame(width: 36)

                        Text(unit.format(day.minTemp))
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.72))
                            .frame(width: 34, alignment: .trailing)

                        temperatureBar(low: day.minTemp, high: day.maxTemp)

                        Text(unit.format(day.maxTemp))
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(width: 34, alignment: .leading)
                    }
                    .padding(.vertical, 3)
                }
            }
        }
    }

    private func temperatureBar(low: Double, high: Double) -> some View {
        let range = max(weekMax - weekMin, 1.0)
        let startRatio = max(0, min(1, (low - weekMin) / range))
        let endRatio = max(startRatio, min(1, (high - weekMin) / range))

        return GeometryReader { proxy in
            let width = proxy.size.width
            let barStart = width * startRatio
            let barWidth = max(width * (endRatio - startRatio), 10)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.black.opacity(0.22))
                    .frame(height: 6)

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.35, green: 0.78, blue: 1.0),
                                Color(red: 1.0, green: 0.82, blue: 0.28),
                                Color(red: 1.0, green: 0.52, blue: 0.24)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: barWidth, height: 6)
                    .offset(x: min(barStart, max(0, width - barWidth)))
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .frame(height: 18)
        .environment(\.layoutDirection, .leftToRight)
    }
}
