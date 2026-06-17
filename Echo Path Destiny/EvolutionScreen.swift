import SwiftUI

struct EvolutionScreen: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var selectedSegment: Segment = .metrics

    enum Segment: String, CaseIterable, Identifiable {
        case metrics = "Metrics"
        case values = "Values"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                EchoBackground()
                ScrollView {
                    VStack(spacing: 20) {
                        EchoHeader(eyebrow: "Evolution", title: "Personal Growth")
                        GrowthSummaryCard(decisions: viewModel.decisions)

                        Picker("Evolution section", selection: $selectedSegment) {
                            ForEach(Segment.allCases) { segment in
                                Text(segment.rawValue).tag(segment)
                            }
                        }
                        .pickerStyle(.segmented)
                        .tint(EchoColor.gold)

                        if selectedSegment == .metrics {
                            MetricsGrid(decisions: viewModel.decisions)
                        } else {
                            ValuesSection(values: values)
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 34)
                }
            }
        }
    }

    private var values: [(String, Double)] {
        let total = max(viewModel.decisions.count, 1)
        let family = Double(viewModel.decisions.filter { !($0.past?.affectedPeople.isEmpty ?? true) || ($0.future?.ripple.isEmpty == false) }.count) / Double(total)
        let growth = Double(viewModel.decisions.filter { $0.past?.verdict != .wrong }.count) / Double(total)
        let freedom = Double(viewModel.decisions.filter { $0.category == .move || $0.title.localizedCaseInsensitiveContains("leave") }.count + 1) / Double(total + 1)
        let security = Double(viewModel.decisions.filter { $0.future?.backupPlan.isEmpty == false }.count + 1) / Double(total + 1)
        let wealth = Double(viewModel.decisions.filter { $0.category == .career || $0.title.localizedCaseInsensitiveContains("job") }.count + 1) / Double(total + 1)
        return [
            ("Family", min(1, family + 0.25)),
            ("Freedom", min(1, freedom + 0.35)),
            ("Security", min(1, security + 0.25)),
            ("Wealth", min(1, wealth + 0.20)),
            ("Growth", min(1, growth + 0.15))
        ]
    }
}

private struct GrowthSummaryCard: View {
    let decisions: [DestinyDecision]

    private var score: Int {
        min(99, decisions.count * 7 + 8)
    }

    private var archetype: (name: String, subtitle: String, progress: Double) {
        switch decisions.count {
        case 0...10:
            ("Impulsive", "First echoes becoming visible", Double(decisions.count) / 10)
        case 11...30:
            ("Conscious", "Patterns recognized, choices named", Double(decisions.count - 10) / 20)
        case 31...60:
            ("Strategist", "Patterns recognized, outcomes anticipated", Double(decisions.count - 30) / 30)
        default:
            ("Destiny Architect", "You design with memory and care", 1)
        }
    }

    var body: some View {
        EchoPanel(tint: EchoColor.purple) {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .stroke(EchoColor.purple, lineWidth: 4)
                            .frame(width: 112, height: 112)
                            .shadow(color: EchoColor.purple, radius: 16)
                        VStack {
                            Text("\(score)")
                                .font(.largeTitle.monospaced())
                                .foregroundStyle(EchoColor.purple)
                            Text("score")
                                .font(.caption)
                                .foregroundStyle(EchoColor.textSecondary)
                        }
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text(archetype.name)
                            .font(EchoFont.cinzelText(.title, weight: .bold))
                            .foregroundStyle(EchoColor.purple)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        Text(archetype.subtitle)
                            .foregroundStyle(EchoColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Progress to Destiny Architect")
                            .foregroundStyle(EchoColor.textSecondary)
                        Spacer()
                        Text("\(Int(archetype.progress * 100))%")
                            .foregroundStyle(EchoColor.purple)
                    }
                    ProgressView(value: archetype.progress)
                        .tint(EchoColor.gold)
                }

                HStack {
                    StageBadge(title: "Impulsive", symbol: "leaf", tint: EchoColor.red, active: decisions.count <= 10)
                    StageBadge(title: "Conscious", symbol: "eye", tint: EchoColor.blue, active: (11...30).contains(decisions.count))
                    StageBadge(title: "Strategist", symbol: "checkerboard.shield", tint: EchoColor.purple, active: (31...60).contains(decisions.count))
                    StageBadge(title: "Destiny", symbol: "sparkles", tint: EchoColor.gold, active: decisions.count > 60)
                }
            }
        }
    }
}

private struct StageBadge: View {
    let title: String
    let symbol: String
    let tint: Color
    let active: Bool

    var body: some View {
        VStack(spacing: 7) {
            Image(systemName: symbol)
                .frame(width: 44, height: 44)
                .background(Circle().fill(tint.opacity(active ? 0.18 : 0.08)))
                .overlay(Circle().stroke(tint.opacity(active ? 0.8 : 0.25), lineWidth: 1))
            Text(title)
                .font(.caption2)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .foregroundStyle(active ? tint : EchoColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct MetricsGrid: View {
    let decisions: [DestinyDecision]

    private var regretFreeRate: Int {
        let past = decisions.compactMap(\.past)
        guard !past.isEmpty else { return 0 }
        let positive = past.filter { $0.verdict != .wrong }.count
        return Int((Double(positive) / Double(past.count)) * 100)
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
            MetricCard(title: "Decisions Recorded", detail: "life nodes mapped", value: "\(decisions.count)", symbol: "chart.bar", tint: EchoColor.blue)
            MetricCard(title: "Crossroads Resolved", detail: "future paths clarified", value: "\(decisions.filter { $0.future?.finalDecision != nil }.count)", symbol: "target", tint: EchoColor.purple)
            MetricCard(title: "Reflection Rate", detail: "nodes with full context", value: "\(decisions.isEmpty ? 0 : 100)%", symbol: "clock", tint: EchoColor.cyan)
            MetricCard(title: "Positive Outcomes", detail: "gold nodes in your tree", value: "\(regretFreeRate)%", symbol: "chart.line.uptrend.xyaxis", tint: EchoColor.gold)
        }
    }
}

private struct MetricCard: View {
    let title: String
    let detail: String
    let value: String
    let symbol: String
    let tint: Color

    var body: some View {
        EchoPanel(tint: tint) {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: symbol)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(tint.opacity(0.14)))
                    .foregroundStyle(tint)
                Text(value)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(.callout)
                    .foregroundStyle(EchoColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 184, alignment: .top)
        }
    }
}

private struct ValuesSection: View {
    let values: [(String, Double)]

    var body: some View {
        VStack(spacing: 18) {
            EchoPanel(tint: EchoColor.purple) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("VALUES RADAR")
                        .font(.caption.monospaced())
                        .tracking(5)
                        .foregroundStyle(EchoColor.purple)
                    Text("Which values drive your decisions most")
                        .foregroundStyle(EchoColor.textSecondary)
                    RadarChart(values: values)
                        .frame(height: 300)
                }
            }

            ForEach(values, id: \.0) { item in
                HStack(spacing: 14) {
                    Text(item.0)
                        .frame(width: 88, alignment: .leading)
                        .foregroundStyle(.white.opacity(0.75))
                    ProgressView(value: item.1)
                        .tint(EchoColor.cyan)
                    Text("\(Int(item.1 * 100))")
                        .font(.callout.monospaced())
                        .foregroundStyle(EchoColor.textSecondary)
                }
            }
        }
    }
}

private struct RadarChart: View {
    let values: [(String, Double)]

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2 + 12)
            let radius = min(size.width, size.height) * 0.34
            let count = values.count

            for ring in 1...4 {
                var path = Path()
                for index in 0..<count {
                    let point = point(index: index, count: count, center: center, radius: radius * CGFloat(ring) / 4)
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
                context.stroke(path, with: .color(.white.opacity(0.10)), lineWidth: 1)
            }

            var valuePath = Path()
            for index in 0..<count {
                let point = point(index: index, count: count, center: center, radius: radius * values[index].1)
                if index == 0 { valuePath.move(to: point) } else { valuePath.addLine(to: point) }
            }
            valuePath.closeSubpath()
            context.fill(valuePath, with: .color(EchoColor.purple.opacity(0.22)))
            context.stroke(valuePath, with: .color(EchoColor.purple), lineWidth: 3)

            for index in 0..<count {
                let labelPoint = point(index: index, count: count, center: center, radius: radius + 32)
                context.draw(Text(values[index].0).font(.callout).foregroundStyle(EchoColor.textSecondary), at: labelPoint, anchor: .center)
            }
        }
    }

    private func point(index: Int, count: Int, center: CGPoint, radius: CGFloat) -> CGPoint {
        let angle = CGFloat(index) / CGFloat(count) * CGFloat.pi * 2 - .pi / 2
        return CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
    }
}
