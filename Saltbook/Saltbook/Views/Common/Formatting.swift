import SwiftUI

nonisolated enum Format {
    /// "4h 12m", or "38m" under an hour.
    static func duration(_ interval: TimeInterval) -> String {
        let text = Duration.seconds(max(0, interval))
            .formatted(.units(allowed: [.hours, .minutes], width: .narrow, zeroValueUnits: .hide))
        return text.isEmpty ? Duration.seconds(0).formatted(.units(allowed: [.minutes], width: .narrow)) : text
    }

    /// "2:14:08"
    static func elapsed(_ interval: TimeInterval) -> String {
        Duration.seconds(Int(max(0, interval))).formatted(.time(pattern: .hourMinuteSecond))
    }

    /// "042°"
    static func course(_ degrees: Double) -> String {
        let whole = Int(degrees.rounded()) % 360
        return String(format: "%03d°", whole)
    }
}

extension SpeedBand {
    var color: Color {
        switch self {
        case .slow: .speedSlow
        case .medium: .speedMedium
        case .fast: .speedFast
        }
    }
}

/// A number with a smaller unit after it, e.g. "18.4 nm".
struct StatValue: View {
    let value: String
    var unit: String?
    var font: Font = .title3.weight(.semibold)
    var color: Color = .primary

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(value)
                .font(font)
                .monospacedDigit()
            if let unit {
                Text(unit)
                    .font(.footnote)
            }
        }
        .foregroundStyle(color)
    }
}

/// A label above a value, used in stat grids and tiles.
struct StatItem: View {
    let label: String
    let value: String
    var unit: String?
    var color: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            StatValue(value: value, unit: unit, color: color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Uppercase small caption above a title ("SATURDAY, NOVEMBER 1").
struct Eyebrow: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .textCase(.uppercase)
            .tracking(0.5)
            .foregroundStyle(.secondary)
    }
}
