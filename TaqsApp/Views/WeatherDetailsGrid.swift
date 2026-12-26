import SwiftUI

struct WeatherDetailsGrid: View {
    let snapshot: WeatherSnapshot
    let unit: TemperatureUnit

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar")
        formatter.timeZone = TimeZone(identifier: snapshot.timezoneIdentifier) ?? TimeZone.current
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            MetricTile(
                icon: "thermometer.medium",
                title: "الإحساس الفعلي",
                value: unit.format(snapshot.apparentTemp, showUnit: true),
                detail: abs(snapshot.apparentTemp - snapshot.currentTemp) < 1.5
                    ? "مشابهة لدرجة الحرارة الفعلية"
                    : (snapshot.apparentTemp > snapshot.currentTemp ? "تبدو أدفأ بسبب الرطوبة" : "تبدو أبرد بسبب الرياح")
            )

            MetricTile(
                icon: "humidity.fill",
                title: "الرطوبة",
                value: "\(snapshot.humidity)%",
                detail: snapshot.humidity > 70 ? "رطوبة مرتفعة" : (snapshot.humidity < 30 ? "جو جاف" : "رطوبة معتدلة")
            )

            MetricTile(
                icon: "wind",
                title: "الرياح",
                value: "\(Int(snapshot.windSpeedKmh.rounded())) كم/س",
                detail: "الاتجاه: \(snapshot.windDirectionArabic)"
            )

            MetricTile(
                icon: "sun.max",
                title: "الأشعة فوق البنفسجية",
                value: String(format: "%.0f", snapshot.uvIndex.rounded()),
                detail: snapshot.uvDescription
            )

            MetricTile(
                icon: "gauge.medium",
                title: "الضغط الجوي",
                value: "\(Int(snapshot.pressureHpa.rounded())) هـ.ب",
                detail: snapshot.pressureDescription
            )

            MetricTile(
                icon: "eye.fill",
                title: "مدى الرؤية",
                value: String(format: "%.1f كم", snapshot.visibilityKm),
                detail: snapshot.visibilityKm >= 10 ? "رؤية واضحة" : "رؤية محدودة"
            )

            MetricTile(
                icon: "sunrise.fill",
                title: "الشروق",
                value: snapshot.sunrise.map { timeFormatter.string(from: $0) } ?? "--:--",
                detail: "بداية النهار"
            )

            MetricTile(
                icon: "sunset.fill",
                title: "الغروب",
                value: snapshot.sunset.map { timeFormatter.string(from: $0) } ?? "--:--",
                detail: "نهاية النهار"
            )
        }
    }
}

private struct MetricTile: View {
    let icon: String
    let title: String
    let value: String
    let detail: String

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .semibold))
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundColor(.white.opacity(0.75))

                Text(value)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)

                Text(detail)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.white.opacity(0.76))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
        }
    }
}
