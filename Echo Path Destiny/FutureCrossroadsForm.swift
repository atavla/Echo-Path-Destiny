import SwiftUI
import UIKit

struct FutureCrossroadsForm: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?

    @State private var title = ""
    @State private var pragmatic = ""
    @State private var emotion = ""
    @State private var ripple = ""
    @State private var backupPlan = ""
    @State private var coolingHours = 12
    @State private var validationMessage: String?
    @State private var activeDecisionID: UUID?
    @State private var coolingEndsAt: Date?

    private enum Field: Hashable {
        case title
        case pragmatic
        case emotion
        case ripple
        case backupPlan
    }

    private let options = [1, 6, 12, 24]

    var body: some View {
        ZStack {
            FutureCrossroadsBackground()

            if let activeDecisionID, let coolingEndsAt {
                FutureCoolingStateView(
                    coolingEndsAt: coolingEndsAt,
                    onBack: { dismiss() },
                    onConfirm: {
                        viewModel.confirmFuture(decisionID: activeDecisionID, finalDecision: title)
                        dismiss()
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.97)))
            } else {
                formContent
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.24), value: activeDecisionID)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    focusedField = nil
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
    }

    private var formContent: some View {
        VStack(spacing: 0) {
            FutureHeader(onBack: { dismiss() })
                .padding(.horizontal, 20)
                .padding(.top, 18)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    crossroadsPanel

                    FuturePerspectiveCard(
                        symbol: "brain.head.profile",
                        title: "Pragmatist",
                        question: "What practical result will this create within one\nyear?",
                        tint: EchoColor.blue,
                        text: $pragmatic
                    )
                    .focused($focusedField, equals: .pragmatic)

                    FuturePerspectiveCard(
                        symbol: "heart",
                        title: "Emotion",
                        question: "How will I feel if I choose this path?",
                        tint: EchoColor.purple,
                        text: $emotion
                    )
                    .focused($focusedField, equals: .emotion)

                    FuturePerspectiveCard(
                        symbol: "water.waves",
                        title: "Ripple Effect",
                        question: "How will this affect the people closest to me?",
                        tint: EchoColor.cyan,
                        text: $ripple
                    )
                    .focused($focusedField, equals: .ripple)

                    FuturePerspectiveCard(
                        symbol: "shield",
                        title: "Backup Plan",
                        question: "What happens if this decision fails?",
                        tint: EchoColor.gold,
                        text: $backupPlan
                    )
                    .focused($focusedField, equals: .backupPlan)

                    coolingPanel

                    if let validationMessage {
                        Text(validationMessage)
                            .font(.callout)
                            .foregroundStyle(EchoColor.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    FuturePrimaryButton(title: "BEGIN COOLING PERIOD", tint: EchoColor.purple) {
                        beginCooling()
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 20)
                .padding(.top, 46)
                .padding(.bottom, 34)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var crossroadsPanel: some View {
        FutureGlassPanel(tint: EchoColor.purple, minHeight: 296) {
            VStack(alignment: .leading, spacing: 26) {
                FutureSectionTitle("THE CROSSROADS", tint: EchoColor.purple)
                TextField(
                    "What is the decision to make?",
                    text: $title,
                    axis: .vertical
                )
                .textFieldStyle(.plain)
                .font(EchoFont.cinzel(26, weight: .regular))
                .lineSpacing(13)
                .foregroundStyle(.white)
                .tint(EchoColor.purple)
                .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
                .focused($focusedField, equals: .title)
            }
        }
    }

    private var coolingPanel: some View {
        VStack(spacing: 24) {
            FutureGlassPanel(tint: EchoColor.purple, minHeight: 166) {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 10) {
                        Image(systemName: "lock")
                        FutureSectionTitle("COOLING PERIOD", tint: EchoColor.purple)
                    }
                    Text("\"Read your thoughts again. Let emotions settle. Clarity\ncomes with time.\"")
                        .font(.title3)
                        .lineSpacing(7)
                        .foregroundStyle(EchoColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 14) {
                ForEach(options, id: \.self) { option in
                    FutureCoolingChip(title: "\(option) hr", isSelected: coolingHours == option) {
                        coolingHours = option
                    }
                }
            }
        }
    }

    private func beginCooling() {
        focusedField = nil
        validationMessage = nil
        let values = [title, pragmatic, emotion, ripple, backupPlan]
        guard values.allSatisfy({ !$0.trimmed.isEmpty }) else {
            validationMessage = "Complete the crossroads and all four perspectives before starting the cooling period."
            return
        }

        let id = viewModel.addFutureCrossroads(
            title: title,
            pragmatic: pragmatic,
            emotion: emotion,
            ripple: ripple,
            backupPlan: backupPlan,
            coolingHours: coolingHours
        )
        activeDecisionID = id
        coolingEndsAt = Date().addingTimeInterval(TimeInterval(coolingHours) * AppConfiguration.secondsPerCoolingHour)
    }
}

struct ConfirmFutureForm: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let decision: DestinyDecision

    var body: some View {
        ZStack {
            FutureCrossroadsBackground()
            FutureClarityUnlockedView {
                viewModel.confirmFuture(decisionID: decision.id, finalDecision: decision.title)
                dismiss()
            }
        }
    }
}

private struct FutureCoolingStateView: View {
    let coolingEndsAt: Date
    let onBack: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
            let remaining = max(0, coolingEndsAt.timeIntervalSince(timeline.date))

            if remaining > 0 {
                FutureTimerActiveView(remaining: remaining, onBack: onBack)
            } else {
                FutureClarityUnlockedView(onConfirm: onConfirm)
            }
        }
    }
}

private struct FutureTimerActiveView: View {
    let remaining: TimeInterval
    let onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            FutureHeader(onBack: onBack)
                .padding(.horizontal, 20)
                .padding(.top, 18)

            Spacer(minLength: 0)

            VStack(spacing: 62) {
                ZStack {
                    Circle()
                        .stroke(EchoColor.purple.opacity(0.18), lineWidth: 20)
                        .frame(width: 322, height: 322)
                        .blur(radius: 10)
                    Circle()
                        .stroke(EchoColor.purple, lineWidth: 7)
                        .frame(width: 282, height: 282)
                        .shadow(color: EchoColor.purple.opacity(0.75), radius: 20)
                    VStack(spacing: 12) {
                        Text(CoolingTimeFormatter.digital(remaining))
                            .font(.system(size: remaining >= 3600 ? 48 : 58, weight: .semibold))
                            .foregroundStyle(EchoColor.purple)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)
                        Text("remaining")
                            .font(.callout)
                            .foregroundStyle(EchoColor.textSecondary)
                    }
                }

                VStack(spacing: 22) {
                    Text("COOLING PERIOD ACTIVE")
                        .font(EchoFont.cinzel(34, weight: .bold))
                        .foregroundStyle(EchoColor.purple)
                        .lineLimit(2)
                        .minimumScaleFactor(0.62)
                    Text("Your analysis is saved. Let emotions rest.\nReturn when the timer expires.")
                        .font(.title3)
                        .lineSpacing(9)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(EchoColor.textSecondary)
                }
            }
            .padding(.horizontal, 28)

            Spacer(minLength: 0)
        }
    }
}

private struct FutureClarityUnlockedView: View {
    let onConfirm: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            FutureHeader(onBack: nil)
                .padding(.horizontal, 20)
                .padding(.top, 18)

            Spacer(minLength: 0)

            VStack(spacing: 56) {
                ZStack {
                    Circle()
                        .stroke(EchoColor.gold.opacity(0.18), lineWidth: 22)
                        .frame(width: 338, height: 338)
                        .blur(radius: 11)
                    Circle()
                        .stroke(EchoColor.gold, lineWidth: 7)
                        .frame(width: 292, height: 292)
                        .shadow(color: EchoColor.gold.opacity(0.78), radius: 22)
                    Circle()
                        .stroke(EchoColor.gold.opacity(0.54), lineWidth: 3)
                        .frame(width: 116, height: 116)
                    Image(systemName: "checkmark")
                        .font(.system(size: 48, weight: .medium))
                        .foregroundStyle(EchoColor.gold)
                }

                VStack(spacing: 24) {
                    Text("CLARITY UNLOCKED")
                        .font(EchoFont.cinzel(33, weight: .bold))
                        .foregroundStyle(EchoColor.gold)
                        .lineLimit(1)
                        .minimumScaleFactor(0.66)
                    Text("Your mind has had time to settle. Review\nyour analysis and commit to the path.")
                        .font(.title3)
                        .lineSpacing(9)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(EchoColor.textSecondary)
                }

                FuturePrimaryButton(title: "CONFIRM & ADD TO PATH TREE", tint: EchoColor.gold, action: onConfirm)
                    .padding(.horizontal, 28)
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 0)
        }
    }
}

private struct FutureCrossroadsBackground: View {
    private let stars: [FutureStar] = [
        .init(x: 0.08, y: 0.15, size: 1.5, alpha: 0.32),
        .init(x: 0.23, y: 0.22, size: 1.7, alpha: 0.24),
        .init(x: 0.55, y: 0.17, size: 2.2, alpha: 0.28),
        .init(x: 0.78, y: 0.12, size: 1.8, alpha: 0.30),
        .init(x: 0.42, y: 0.36, size: 1.5, alpha: 0.25),
        .init(x: 0.56, y: 0.38, size: 3.2, alpha: 0.34),
        .init(x: 0.88, y: 0.55, size: 2.6, alpha: 0.36),
        .init(x: 0.18, y: 0.62, size: 1.7, alpha: 0.27),
        .init(x: 0.68, y: 0.70, size: 1.5, alpha: 0.22),
        .init(x: 0.91, y: 0.84, size: 3.5, alpha: 0.36),
        .init(x: 0.14, y: 0.91, size: 1.5, alpha: 0.24),
        .init(x: 0.39, y: 0.94, size: 1.7, alpha: 0.25)
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.06, blue: 0.24),
                    Color(red: 0.06, green: 0.02, blue: 0.12),
                    Color.black
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [EchoColor.purple.opacity(0.24), .clear],
                center: .top,
                startRadius: 30,
                endRadius: 520
            )
            .blendMode(.screen)

            Canvas { context, size in
                for star in stars {
                    let point = CGPoint(x: size.width * star.x, y: size.height * star.y)
                    let rect = CGRect(
                        x: point.x - star.size / 2,
                        y: point.y - star.size / 2,
                        width: star.size,
                        height: star.size
                    )
                    context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(star.alpha)))
                    if star.size > 2.4 {
                        var flare = Path()
                        flare.move(to: CGPoint(x: point.x - star.size * 1.7, y: point.y))
                        flare.addLine(to: CGPoint(x: point.x + star.size * 1.7, y: point.y))
                        flare.move(to: CGPoint(x: point.x, y: point.y - star.size * 1.7))
                        flare.addLine(to: CGPoint(x: point.x, y: point.y + star.size * 1.7))
                        context.stroke(flare, with: .color(.white.opacity(star.alpha * 0.68)), lineWidth: 0.8)
                    }
                }
            }

            LinearGradient(
                colors: [.clear, Color.black.opacity(0.68)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

private struct FutureStar {
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let alpha: Double
}

private struct FutureHeader: View {
    let onBack: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 22) {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 72, height: 72)
                        .background(Circle().fill(Color.white.opacity(0.10)))
                        .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            } else {
                Color.clear.frame(width: 72, height: 72)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("FUTURE CROSSROADS")
                    .font(EchoFont.cinzel(15, weight: .regular))
                    .tracking(9)
                    .foregroundStyle(EchoColor.purple.opacity(0.88))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Text("DECISION SIMULATOR")
                    .font(EchoFont.cinzel(30, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.62)
            }
            .padding(.top, 5)
            Spacer(minLength: 0)
        }
    }
}

private struct FutureGlassPanel<Content: View>: View {
    let tint: Color
    let minHeight: CGFloat
    let content: Content

    init(tint: Color, minHeight: CGFloat, @ViewBuilder content: () -> Content) {
        self.tint = tint
        self.minHeight = minHeight
        self.content = content()
    }

    var body: some View {
        content
            .padding(.horizontal, 32)
            .padding(.vertical, 30)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                tint.opacity(0.22),
                                Color(red: 0.02, green: 0.025, blue: 0.07).opacity(0.92)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(tint.opacity(0.36), lineWidth: 1)
                    )
                    .shadow(color: tint.opacity(0.12), radius: 20)
            )
    }
}

private struct FutureSectionTitle: View {
    let text: String
    let tint: Color

    init(_ text: String, tint: Color) {
        self.text = text
        self.tint = tint
    }

    var body: some View {
        Text(text)
            .font(EchoFont.cinzel(17, weight: .bold))
            .tracking(4)
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.58)
    }
}

private struct FuturePerspectiveCard: View {
    let symbol: String
    let title: String
    let question: String
    let tint: Color
    @Binding var text: String

    var body: some View {
        FutureGlassPanel(tint: tint, minHeight: 288) {
            VStack(alignment: .leading, spacing: 26) {
                HStack(alignment: .top, spacing: 24) {
                    Image(systemName: symbol)
                        .font(.title3.weight(.medium))
                        .frame(width: 64, height: 64)
                        .background(Circle().fill(tint.opacity(0.13)))
                        .overlay(Circle().stroke(tint.opacity(0.30), lineWidth: 1))
                        .foregroundStyle(tint)

                    VStack(alignment: .leading, spacing: 8) {
                        FutureSectionTitle(title.uppercased(), tint: tint)
                        Text(question)
                            .font(.title3)
                            .lineSpacing(5)
                            .foregroundStyle(EchoColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                TextField("Write your honest answer...", text: $text, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .lineSpacing(8)
                    .foregroundStyle(.white)
                    .tint(tint)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity, minHeight: 116, alignment: .topLeading)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.black.opacity(0.29))
                    )
            }
        }
    }
}

private struct FutureCoolingChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(isSelected ? EchoColor.purple : EchoColor.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 76)
                .background(
                    Capsule()
                        .fill(isSelected ? EchoColor.purple.opacity(0.15) : Color.white.opacity(0.07))
                )
                .overlay(
                    Capsule()
                        .stroke(isSelected ? EchoColor.purple.opacity(0.72) : Color.white.opacity(0.12), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

private struct FuturePrimaryButton: View {
    let title: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(EchoFont.cinzel(20, weight: .bold))
                .tracking(3)
                .lineLimit(1)
                .minimumScaleFactor(0.58)
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .frame(height: 76)
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(tint.opacity(0.13))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(tint.opacity(0.66), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
