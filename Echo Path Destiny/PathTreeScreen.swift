import SwiftUI

struct PathTreeScreen: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Binding var selectedTab: EchoTab
    @State private var selectedDecisionID: UUID?
    @State private var showingPastForm = false
    @State private var showingFutureForm = false
    @State private var showingConfirmForm = false

    private var selectedDecision: DestinyDecision? {
        viewModel.decisions.first(where: { $0.id == selectedDecisionID })
    }

    var body: some View {
        NavigationStack {
            ZStack {
                EchoBackground()
                VStack(spacing: 0) {
                    HStack(alignment: .top) {
                        EchoHeader(
                            eyebrow: "Echo Path",
                            title: "Your Destiny Map",
                            trailing: AnyView(
                                VStack(alignment: .trailing, spacing: 6) {
                                    Text("\(viewModel.decisions.count + 1) nodes • \(max(viewModel.decisions.count, 0)) paths")
                                        .font(.callout.monospaced())
                                        .foregroundStyle(EchoColor.textSecondary)
                                    Text("⚡ \(archetype) • Lv \(level)")
                                        .font(.callout.monospaced())
                                        .foregroundStyle(EchoColor.gold)
                                }
                            )
                        )
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 18)

                    ZStack(alignment: .bottom) {
                        PathTreeSpriteView(
                            decisions: viewModel.decisions,
                            people: viewModel.people,
                            savedPositions: viewModel.nodePositions,
                            onPositionsChanged: { positions in
                                viewModel.updateNodePositions(positions)
                            }
                        ) { id in
                            selectedDecisionID = id
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        VStack(spacing: 16) {
                            if let selectedDecision {
                                DecisionSelectionCard(decision: selectedDecision) {
                                    selectedDecisionID = nil
                                } confirmAction: {
                                    showingConfirmForm = true
                                }
                                .padding(.horizontal, 18)
                            } else if viewModel.decisions.isEmpty && !viewModel.state.dismissedPathTip {
                                TipCard {
                                    viewModel.dismissPathTip()
                                }
                                .padding(.horizontal, 18)
                            }

                            HStack(spacing: 14) {
                                EchoButton(title: "Reflect on Past", systemImage: "hourglass", role: .primary(EchoColor.gold)) {
                                    showingPastForm = true
                                }
                                EchoButton(title: "Future Crossroads", systemImage: "safari", role: .primary(EchoColor.cyan)) {
                                    showingFutureForm = true
                                }
                            }
                            .padding(.horizontal, 18)

                            Text("PINCH • SCROLL • DRAG")
                                .font(.caption2.monospaced())
                                .tracking(5)
                                .foregroundStyle(Color.white.opacity(0.28))
                                .padding(.bottom, 8)
                        }
                    }
                }
            }
            .fullScreenCover(isPresented: $showingPastForm) {
                PastReflectionForm()
                    .environmentObject(viewModel)
            }
            .fullScreenCover(isPresented: $showingFutureForm) {
                FutureCrossroadsForm()
                    .environmentObject(viewModel)
            }
            .fullScreenCover(isPresented: $showingConfirmForm) {
                if let selectedDecision {
                    ConfirmFutureForm(decision: selectedDecision)
                        .environmentObject(viewModel)
                }
            }
        }
    }

    private var archetype: String {
        switch viewModel.decisions.count {
        case 0...10: "Impulsive"
        case 11...30: "Conscious"
        case 31...60: "Strategist"
        default: "Destiny"
        }
    }

    private var level: Int {
        max(1, min(9, viewModel.decisions.count / 10 + 1))
    }
}

private struct TipCard: View {
    let close: () -> Void

    var body: some View {
        EchoPanel(tint: EchoColor.cyan) {
            HStack(alignment: .top, spacing: 12) {
                Circle()
                    .fill(EchoColor.cyan)
                    .frame(width: 14, height: 14)
                    .shadow(color: EchoColor.cyan, radius: 12)
                VStack(alignment: .leading, spacing: 12) {
                    Text("TIP")
                        .font(EchoFont.cinzelText(.headline, weight: .bold))
                        .foregroundStyle(EchoColor.cyan)
                    Text("Your journey starts here. Add a past echo or open a future crossroads to grow your path.")
                        .foregroundStyle(EchoColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button(action: close) {
                    Image(systemName: "xmark")
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss tip")
            }
        }
    }
}

private struct DecisionSelectionCard: View {
    let decision: DestinyDecision
    let closeAction: () -> Void
    let confirmAction: () -> Void

    private var tint: Color {
        switch decision.displayVerdict {
        case .right, .confirmed: EchoColor.gold
        case .wrong: EchoColor.red
        case .mixed: EchoColor.purple
        }
    }

    var body: some View {
        EchoPanel(tint: tint) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Circle().fill(tint).frame(width: 12, height: 12)
                    Text(decision.title)
                        .font(EchoFont.cinzelText(.title3, weight: .bold))
                        .foregroundStyle(tint)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                    Spacer()
                    Text("\(decision.year)")
                        .font(.callout.monospaced())
                        .foregroundStyle(EchoColor.textSecondary)
                    Button(action: closeAction) {
                        Image(systemName: "xmark")
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(Color.white.opacity(0.10)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close selected node")
                }

                if let past = decision.past {
                    Text(past.ripple.isEmpty ? past.verdict.title : past.ripple)
                        .foregroundStyle(EchoColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let future = decision.future {
                    Text(future.finalDecision ?? future.ripple)
                        .foregroundStyle(EchoColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if future.finalDecision == nil {
                        CoolingStatusView(future: future, confirmAction: confirmAction)
                    }
                }
            }
        }
    }
}

private struct CoolingStatusView: View {
    let future: FutureCrossroads
    let confirmAction: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let remaining = future.coolingEndsAt.timeIntervalSince(timeline.date)
            if remaining > 0 {
                HStack {
                    Image(systemName: "lock")
                    Text("\(CoolingTimeFormatter.compact(remaining)) remaining")
                    Spacer()
                    Text("Cooling")
                }
                .font(.callout.monospaced())
                .foregroundStyle(EchoColor.purple)
            } else {
                EchoButton(title: "Confirm Final Decision", systemImage: "checkmark.circle", role: .primary(EchoColor.gold), action: confirmAction)
            }
        }
    }
}
