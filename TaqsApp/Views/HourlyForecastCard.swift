import SwiftUI

struct HourlyForecastCard: View {
    let hourly: [HourlyPoint]
    let timezoneIdentifier: String
    let unit: TemperatureUnit

    private var hourFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.timeZone = TimeZone(identifier: timezoneIdentifier) ?? TimeZone.current
        formatter.dateFormat = "ha"
        return formatter
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 6) {
                    Image(systemName: "clock")
                        .font(.system(size: 12, weight: .semibold))
                    Text("التوقعات بالساعة")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.8))

                Divider()
                    .background(Color.white.opacity(0.18))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(Array(hourly.enumerated()), id: \.element.id) { index, point in
                            VStack(spacing: 10) {
                                Text(index == 0 ? "الآن" : hourFormatter.string(from: point.time))
                                    .font(.system(size: 13, weight: index == 0 ? .bold : .medium))
                                    .foregroundColor(.white.opacity(index == 0 ? 1 : 0.85))
                                    .lineLimit(1)

                                VStack(spacing: 4) {
                                    Image(systemName: point.condition.sfSymbol(isDay: point.isDay))
                                        .renderingMode(.original)
                                        .font(.system(size: 22))
                                        .frame(height: 26)

                                    if point.precipitationProbability >= 15 {
                                        Text("\(point.precipitationProbability)%")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(Color(red: 0.56, green: 0.86, blue: 1.0))
                                    } else {
                                        Text(" ")
                                            .font(.system(size: 11))
                                    }
                                }

                                Text(unit.format(point.temperature))
                                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .frame(minWidth: 46)
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.vertical, 2)
                }
            }
        }
    }
}
