import SwiftUI

struct CurrentWeatherHeader: View {
    let snapshot: WeatherSnapshot
    let unit: TemperatureUnit

    var body: some View {
        VStack(spacing: 8) {
            if !snapshot.city.subtitle.isEmpty {
                Text(snapshot.city.subtitle)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
            }

            Image(systemName: snapshot.condition.sfSymbol(isDay: snapshot.isDay))
                .renderingMode(.original)
                .font(.system(size: 72))
                .shadow(color: Color.black.opacity(0.15), radius: 10, x: 0, y: 6)
                .padding(.top, 6)

            Text(unit.format(snapshot.currentTemp))
                .font(.system(size: 86, weight: .thin, design: .rounded))
                .foregroundColor(.white)
                .animation(.easeInOut(duration: 0.2), value: unit)
                .shadow(color: Color.black.opacity(0.12), radius: 6, x: 0, y: 4)

            Text(snapshot.condition.arabicDescription(isDay: snapshot.isDay))
                .font(.system(size: 21, weight: .semibold))
                .foregroundColor(.white.opacity(0.95))

            HStack(spacing: 14) {
                Label("العظمى \(unit.format(snapshot.todayHigh))", systemImage: "arrow.up")
                Label("الصغرى \(unit.format(snapshot.todayLow))", systemImage: "arrow.down")
            }
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(.white.opacity(0.92))
            .padding(.horizontal, 16)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.14), in: Capsule())
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.16), lineWidth: 0.7)
            )
            .padding(.top, 4)

            Text("الإحساس الفعلي \(unit.format(snapshot.apparentTemp, showUnit: true))")
                .font(.system(size: 13, weight: .regular))
                .foregroundColor(.white.opacity(0.78))
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }
}
