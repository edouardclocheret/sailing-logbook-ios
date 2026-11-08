import Charts
import SwiftUI

/// Speed over time. Dragging selects a moment, which the map highlights.
struct SpeedChartCard: View {
    let plot: [TrackPlotPoint]
    let stats: TrackStats
    let pauses: [PauseInterval]
    @Binding var selectedDate: Date?

    @AppStorage(SpeedUnit.storageKey) private var speedUnit: SpeedUnit = .knots
    /// The live drag position; cleared by Charts when the finger lifts.
    @State private var dragDate: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Speed")
                    .font(.headline)
                Spacer()
                if let selectionText {
                    // The last scrubbed point stays on the map until cleared here.
                    Button {
                        selectedDate = nil
                    } label: {
                        Label(selectionText, systemImage: "xmark.circle.fill")
                            .labelStyle(TrailingIconLabelStyle())
                    }
                    .font(.footnote)
                    .monospacedDigit()
                    .accessibilityLabel("Selected \(selectionText)")
                    .accessibilityHint("Clears the selected point")
                } else {
                    Text("Drag to scrub the map")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            chart
                .frame(height: 180)
            SpeedBandBar(timeInBands: stats.timeInBands, unit: speedUnit)
        }
        .padding(16)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
    }

    private var chart: some View {
        Chart {
            ForEach(stats.anchorIntervals, id: \.start) { interval in
                RectangleMark(xStart: .value("Start", interval.start), xEnd: .value("End", interval.end))
                    .foregroundStyle(Color.secondary.opacity(0.12))
                    .annotation(position: .top, alignment: .center) {
                        Text("anchor").font(.caption2).foregroundStyle(.secondary)
                    }
            }
            ForEach(closedPauses, id: \.start) { interval in
                RectangleMark(xStart: .value("Start", interval.start), xEnd: .value("End", interval.end))
                    .foregroundStyle(Color.secondary.opacity(0.12))
                    .annotation(position: .top, alignment: .center) {
                        Text("paused").font(.caption2).foregroundStyle(.secondary)
                    }
            }
            ForEach(plot, id: \.timestamp) { point in
                LineMark(
                    x: .value("Time", point.timestamp),
                    y: .value("Speed", speedUnit.value(fromMetersPerSecond: point.speed)),
                    series: .value("Segment", point.segment)
                )
                .foregroundStyle(Color.speedMedium)
                .interpolationMethod(.monotone)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            if let date = stats.maxSpeedDate, let speed = stats.maxSpeed {
                RuleMark(x: .value("Top speed time", date))
                    .foregroundStyle(Color.speedFast)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                PointMark(
                    x: .value("Top speed time", date),
                    y: .value("Top speed", speedUnit.value(fromMetersPerSecond: speed))
                )
                .foregroundStyle(Color.speedFast)
                .symbolSize(60)
            }
            if let selected = selectedPoint {
                RuleMark(x: .value("Selected", selected.timestamp))
                    .foregroundStyle(Color.primary.opacity(0.4))
            }
        }
        .chartXSelection(value: $dragDate)
        .onChange(of: dragDate) { _, date in
            if let date { selectedDate = date }
        }
        .chartYScale(domain: 0...yMax)
        .chartYAxis {
            AxisMarks(position: .trailing) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let speed = value.as(Double.self) {
                        Text("\(speed.formatted(.number.precision(.fractionLength(0...1)))) \(speedUnit.symbol)")
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisValueLabel(format: .dateTime.hour().minute())
            }
        }
    }

    /// Top of the y-axis in display units, with headroom above the fastest point.
    private var yMax: Double {
        let fastest = plot.map(\.speed).max() ?? 0
        return max(1, speedUnit.value(fromMetersPerSecond: max(fastest, stats.maxSpeed ?? 0)) * 1.15)
    }

    private var closedPauses: [DateInterval] {
        pauses.compactMap { pause in
            guard let end = pause.end, end > pause.start else { return nil }
            return DateInterval(start: pause.start, end: end)
        }
    }

    private var selectedPoint: TrackPlotPoint? {
        selectedDate.flatMap { TrackPlot.nearest(to: $0, in: plot) }
    }

    private var selectionText: String? {
        guard let point = selectedPoint else { return nil }
        let time = point.timestamp.formatted(date: .omitted, time: .shortened)
        return "\(time) · \(speedUnit.number(point.speed)) \(speedUnit.symbol)"
    }
}

/// Share of moving time spent in each speed band.
private struct SpeedBandBar: View {
    let timeInBands: [SpeedBand: TimeInterval]
    let unit: SpeedUnit
    var bands = SpeedBands.default

    var body: some View {
        let total = timeInBands.values.reduce(0, +)
        if total > 0 {
            VStack(alignment: .leading, spacing: 8) {
                GeometryReader { proxy in
                    HStack(spacing: 2) {
                        ForEach(SpeedBand.allCases, id: \.self) { band in
                            let share = (timeInBands[band] ?? 0) / total
                            if share > 0 {
                                Capsule()
                                    .fill(band.color)
                                    .frame(width: max(4, (proxy.size.width - 4) * share))
                            }
                        }
                    }
                }
                .frame(height: 8)
                .accessibilityHidden(true)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        labels(total: total)
                    }
                    VStack(alignment: .leading, spacing: 4) { labels(total: total) }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
        }
    }

    @ViewBuilder
    private func labels(total: TimeInterval) -> some View {
        ForEach(SpeedBand.allCases, id: \.self) { band in
            let share = (timeInBands[band] ?? 0) / total
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(band.color)
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
                Text("\(label(for: band)) · \(share.formatted(.percent.precision(.fractionLength(0))))")
                    .fixedSize()
            }
        }
    }

    private func label(for band: SpeedBand) -> String {
        let medium = whole(bands.mediumFrom)
        let fast = whole(bands.fastFrom)
        switch band {
        case .slow: return String(localized: "Under \(medium) \(unit.symbol)")
        case .medium: return "\(medium)–\(fast) \(unit.symbol)"
        case .fast: return String(localized: "Over \(fast) \(unit.symbol)")
        }
    }

    private func whole(_ metersPerSecond: Double) -> String {
        unit.value(fromMetersPerSecond: metersPerSecond).formatted(.number.precision(.fractionLength(0)))
    }
}

private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
                .foregroundStyle(.tertiary)
        }
    }
}
