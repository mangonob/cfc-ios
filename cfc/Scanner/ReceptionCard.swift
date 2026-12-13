import SwiftUI

struct ReceptionCard: View {
    let reception: Reception

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    var body: some View {
        let progress = reception.progress
        let fraction = progress?.fraction ?? 0
        let estimate = reception.estimate()

        VStack(spacing: 0) {
            pair {
                Text(LocalizedStringKey(reception.status))
            } value: {
                Text(fraction, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
                    .foregroundStyle(progress == nil ? Color(.textSecondary) : .primary)
            }
            .font(.headline)
            .frame(minHeight: 22)
            .accessibilityElement(children: .combine)

            Capsule()
                .fill(Color(.progressTrack))
                .overlay(alignment: .leading) {
                    GeometryReader { geometry in
                        Capsule()
                            .fill(reception.isPaused ? Color(.textMuted) : Color(.actionPrimary))
                            .frame(width: geometry.size.width * fraction)
                    }
                }
                .frame(height: 4)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .accessibilityHidden(true)

            pair {
                Text(verbatim: progress.map(capacity) ?? "0 KB")
            } value: {
                if let estimate {
                    Text("剩余 \(duration(estimate.secondsRemaining))")
                }
            }
            .font(.footnote)
            .foregroundStyle(Color(.textSecondary))
            .frame(minHeight: 18)
            .padding(.bottom, 14)
            .accessibilityElement(children: .combine)

            metric("接收速度", value: estimate.map {
                String(format: "%.1f KB/s", locale: locale, $0.bytesPerSecond / 1_000)
            })
            metric("预计完成时间", value: estimate.map {
                Date.now.addingTimeInterval(TimeInterval($0.secondsRemaining))
                    .formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale))
            })
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
        .padding(.bottom, 7)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 26))
    }

    private func metric(_ label: LocalizedStringKey, value: String?) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color(uiColor: .separator)).frame(height: 0.5)
            pair {
                Text(label)
            } value: {
                Text(verbatim: value ?? "—")
                    .monospacedDigit()
                    .foregroundStyle(value == nil ? Color(.textMuted) : Color(.textSecondary))
            }
            .font(.body)
            .padding(.vertical, typeSize.isAccessibilitySize ? 10 : 0)
            .frame(minHeight: 48)
            .accessibilityElement(children: .combine)
        }
    }

    private func pair<Label: View, Value: View>(
        @ViewBuilder _ label: () -> Label, @ViewBuilder value: () -> Value
    ) -> some View {
        ViewThatFits(in: .horizontal) {
            if !typeSize.isAccessibilitySize {
                HStack(spacing: 0) {
                    label()
                    Spacer(minLength: 4)
                    value()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 4) {
                label()
                value()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func capacity(_ progress: TransferProgress) -> String {
        let mb = progress.total >= 1_000_000
        let unit = mb ? "MB" : "KB"
        let scale = mb ? 1_000_000.0 : 1_000.0
        return String(format: "%.2f %@ / %.2f %@", locale: locale, Double(progress.received) / scale, unit,
                      Double(progress.total) / scale, unit)
    }

    private func duration(_ seconds: Int) -> String {
        if locale.language.languageCode == "zh", locale.language.script != "Hant" {
            if seconds < 60 { return "\(seconds) 秒" }
            if seconds < 3600 { return "\(seconds / 60) 分 \(seconds % 60) 秒" }
            return "\(seconds / 3600) 小时 \(seconds % 3600 / 60) 分"
        }
        let units: Set<Duration.UnitsFormatStyle.Unit> = seconds < 3600 ? [.minutes, .seconds] : [.hours, .minutes]
        return Duration.seconds(seconds).formatted(.units(allowed: units, width: .narrow).locale(locale))
    }
}
