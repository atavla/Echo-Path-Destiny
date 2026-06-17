import SwiftUI

struct PastReflectionForm: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?

    @State private var step = 0
    @State private var title = ""
    @State private var category: LifeCategory = .career
    @State private var before = ""
    @State private var after = ""
    @State private var selectedPeople = Set<UUID>()
    @State private var selectedFallbackRoles = Set<String>()
    @State private var ripple = ""
    @State private var verdict: DecisionVerdict?
    @State private var validationMessage: String?
    @State private var showingSuccess = false

    private enum Field: Hashable {
        case title
        case before
        case after
        case ripple
    }

    private let steps = ["Event", "Evolution", "Ripple", "Verdict"]
    private let fallbackRoles = ["Partner", "Child", "Parent", "Friend", "Sibling", "Mentor"]

    var body: some View {
        ZStack {
            PastEchoBackground()

            if showingSuccess {
                PastEchoSuccessView()
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.35) {
                            dismiss()
                        }
                    }
            } else {
                content
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.22), value: showingSuccess)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            VStack(spacing: 20) {
                PastEchoHeader { dismiss() }
                progress
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    currentStep
                    if let validationMessage {
                        Text(validationMessage)
                            .font(.callout)
                            .foregroundStyle(EchoColor.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 2)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 34)
                .padding(.bottom, 126)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom) {
            bottomActions
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 18)
                .background(
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0),
                            Color.black.opacity(0.56),
                            Color.black.opacity(0.86)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea()
                )
        }
    }

    private var progress: some View {
        HStack(spacing: 12) {
            ForEach(steps.indices, id: \.self) { index in
                VStack(spacing: 9) {
                    Capsule()
                        .fill(index <= step ? EchoColor.gold : Color.white.opacity(0.13))
                        .frame(height: 4)
                        .shadow(color: index <= step ? EchoColor.gold.opacity(0.55) : .clear, radius: 4)
                    Text(steps[index])
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(index <= step ? EchoColor.gold : Color(red: 0.62, green: 0.66, blue: 0.82))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
            }
        }
    }

    @ViewBuilder
    private var currentStep: some View {
        switch step {
        case 0:
            eventStep
        case 1:
            evolutionStep
        case 2:
            rippleStep
        default:
            verdictStep
        }
    }

    private var eventStep: some View {
        VStack(spacing: 28) {
            PastTextPanel(tint: EchoColor.gold, minHeight: 274) {
                VStack(alignment: .leading, spacing: 24) {
                    PastSectionTitle("WHAT HAPPENED?", tint: EchoColor.gold)
                    PastTextInput(
                        placeholder: "e.g. Moved to another city, Started my\ncompany, Ended a relationship...",
                        text: $title,
                        minHeight: 150
                    )
                    .focused($focusedField, equals: .title)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 3), spacing: 14) {
                ForEach(LifeCategory.allCases) { item in
                    PastPill(title: item.rawValue, isSelected: item == category, tint: EchoColor.gold) {
                        category = item
                    }
                }
            }
        }
    }

    private var evolutionStep: some View {
        VStack(spacing: 26) {
            PastTextPanel(tint: EchoColor.blue, minHeight: 220) {
                VStack(alignment: .leading, spacing: 24) {
                    PastSectionTitle("WHO WAS I BEFORE THIS DECISION?", tint: EchoColor.blue)
                    PastTextInput(
                        placeholder: "Describe your mindset, fears, values, and\nidentity before this moment...",
                        text: $before,
                        minHeight: 112
                    )
                    .focused($focusedField, equals: .before)
                }
            }

            PastTextPanel(tint: EchoColor.purple, minHeight: 220) {
                VStack(alignment: .leading, spacing: 24) {
                    PastSectionTitle("WHO DID I BECOME BECAUSE OF IT?", tint: EchoColor.purple)
                    PastTextInput(
                        placeholder: "How did this reshape your identity,\nrelationships, and worldview...",
                        text: $after,
                        minHeight: 112
                    )
                    .focused($focusedField, equals: .after)
                }
            }
        }
    }

    private var rippleStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Who was affected by this decision?")
                .font(.title3)
                .foregroundStyle(EchoColor.textSecondary)

            FlowLayout(spacing: 12) {
                if viewModel.people.isEmpty {
                    ForEach(fallbackRoles, id: \.self) { role in
                        PastRoleChip(
                            title: role,
                            isSelected: selectedFallbackRoles.contains(role),
                            tint: EchoColor.gold
                        ) {
                            if selectedFallbackRoles.contains(role) {
                                selectedFallbackRoles.remove(role)
                            } else {
                                selectedFallbackRoles.insert(role)
                            }
                        }
                    }
                } else {
                    ForEach(viewModel.people) { person in
                        PastRoleChip(
                            title: person.name,
                            isSelected: selectedPeople.contains(person.id),
                            tint: Color(hex: person.accentHex)
                        ) {
                            if selectedPeople.contains(person.id) {
                                selectedPeople.remove(person.id)
                            } else {
                                selectedPeople.insert(person.id)
                            }
                        }
                    }
                }
            }

            PastTextPanel(tint: EchoColor.cyan, minHeight: 316) {
                VStack(alignment: .leading, spacing: 24) {
                    PastSectionTitle("HOW DID THIS DECISION CHANGE THEIR LIVES?", tint: EchoColor.cyan)
                    PastTextInput(
                        placeholder: "Describe the ripple effects on the people\nyou've selected...",
                        text: $ripple,
                        minHeight: 190
                    )
                    .focused($focusedField, equals: .ripple)
                }
            }
        }
    }

    private var verdictStep: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("LOOKING BACK, HOW DO YOU JUDGE THIS?")
                .font(EchoFont.cinzel(17, weight: .regular))
                .tracking(4)
                .foregroundStyle(Color.white.opacity(0.42))
                .frame(maxWidth: .infinity, alignment: .center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)

            VStack(spacing: 20) {
                PastVerdictCard(
                    title: "Right Decision",
                    symbol: "checkmark.circle",
                    tint: EchoColor.blue,
                    isSelected: verdict == .right
                ) {
                    verdict = .right
                }
                PastVerdictCard(
                    title: "Wrong Decision",
                    symbol: "xmark.circle",
                    tint: EchoColor.red,
                    isSelected: verdict == .wrong
                ) {
                    verdict = .wrong
                }
                PastVerdictCard(
                    title: "Mixed Feelings",
                    symbol: "scalemass",
                    tint: EchoColor.purple,
                    isSelected: verdict == .mixed
                ) {
                    verdict = .mixed
                }
            }
        }
    }

    private var bottomActions: some View {
        HStack(spacing: 18) {
            if step > 0 {
                PastBottomButton(title: "Back", role: .secondary) {
                    validationMessage = nil
                    step -= 1
                }
            }

            PastBottomButton(
                title: step == steps.count - 1 ? "ADD TO PATH TREE" : "Continue",
                role: .primary,
                isDisabled: isPrimaryDisabled
            ) {
                continueTapped()
            }
        }
    }

    private var isPrimaryDisabled: Bool {
        step == steps.count - 1 && verdict == nil
    }

    private func continueTapped() {
        validationMessage = nil
        focusedField = nil

        switch step {
        case 0 where title.trimmed.isEmpty:
            validationMessage = "Describe what happened before continuing."
        case 1 where before.trimmed.isEmpty || after.trimmed.isEmpty:
            validationMessage = "Fill both reflection fields before continuing."
        case 2 where ripple.trimmed.isEmpty:
            validationMessage = "Describe at least one ripple effect."
        case 3 where verdict == nil:
            validationMessage = "Choose how you judge this decision today."
        case 3:
            viewModel.addPastReflection(
                title: title,
                category: category,
                before: before,
                after: after,
                affected: Array(selectedPeople),
                ripple: ripple,
                verdict: verdict ?? .mixed
            )
            showingSuccess = true
        default:
            step += 1
        }
    }
}

private struct PastEchoBackground: View {
    private let stars: [PastStar] = [
        .init(x: 0.06, y: 0.13, size: 1.5, alpha: 0.34),
        .init(x: 0.27, y: 0.18, size: 2.8, alpha: 0.28),
        .init(x: 0.78, y: 0.07, size: 1.6, alpha: 0.36),
        .init(x: 0.91, y: 0.17, size: 1.8, alpha: 0.32),
        .init(x: 0.64, y: 0.28, size: 3.0, alpha: 0.26),
        .init(x: 0.20, y: 0.42, size: 1.8, alpha: 0.34),
        .init(x: 0.44, y: 0.51, size: 1.7, alpha: 0.30),
        .init(x: 0.73, y: 0.64, size: 2.1, alpha: 0.24),
        .init(x: 0.09, y: 0.66, size: 3.4, alpha: 0.42),
        .init(x: 0.58, y: 0.76, size: 1.7, alpha: 0.28),
        .init(x: 0.84, y: 0.84, size: 1.9, alpha: 0.26),
        .init(x: 0.24, y: 0.94, size: 1.6, alpha: 0.24),
        .init(x: 0.35, y: 0.32, size: 1.4, alpha: 0.30),
        .init(x: 0.47, y: 0.39, size: 1.5, alpha: 0.26),
        .init(x: 0.86, y: 0.54, size: 1.6, alpha: 0.30),
        .init(x: 0.15, y: 0.79, size: 1.4, alpha: 0.25),
        .init(x: 0.62, y: 0.58, size: 1.5, alpha: 0.22),
        .init(x: 0.97, y: 0.34, size: 1.3, alpha: 0.28)
    ]

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.15, green: 0.10, blue: 0.03),
                    Color(red: 0.08, green: 0.05, blue: 0.02),
                    Color.black
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [EchoColor.gold.opacity(0.18), .clear],
                center: .top,
                startRadius: 40,
                endRadius: 420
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
                    if star.size > 2.5 {
                        var flare = Path()
                        flare.move(to: CGPoint(x: point.x - star.size * 1.8, y: point.y))
                        flare.addLine(to: CGPoint(x: point.x + star.size * 1.8, y: point.y))
                        flare.move(to: CGPoint(x: point.x, y: point.y - star.size * 1.8))
                        flare.addLine(to: CGPoint(x: point.x, y: point.y + star.size * 1.8))
                        context.stroke(flare, with: .color(.white.opacity(star.alpha * 0.72)), lineWidth: 0.8)
                    }
                }
            }

            LinearGradient(
                colors: [.clear, Color.black.opacity(0.72)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

private struct PastStar {
    let x: CGFloat
    let y: CGFloat
    let size: CGFloat
    let alpha: Double
}

private struct PastEchoHeader: View {
    let backAction: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 22) {
            Button(action: backAction) {
                Image(systemName: "chevron.left")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 72, height: 72)
                    .background(Circle().fill(Color.white.opacity(0.10)))
                    .overlay(Circle().stroke(Color.white.opacity(0.20), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")

            VStack(alignment: .leading, spacing: 8) {
                Text("PAST ECHO")
                    .font(EchoFont.cinzel(15, weight: .regular))
                    .tracking(9)
                    .foregroundStyle(EchoColor.gold.opacity(0.8))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text("REFLECT ON THE PAST")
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

private struct PastTextPanel<Content: View>: View {
    let tint: Color
    var minHeight: CGFloat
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
                                Color(red: 0.02, green: 0.025, blue: 0.05).opacity(0.96),
                                Color.black.opacity(0.90)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(tint.opacity(0.28), lineWidth: 1)
                    )
                    .shadow(color: tint.opacity(0.10), radius: 18)
            )
    }
}

private struct PastSectionTitle: View {
    let text: String
    let tint: Color

    init(_ text: String, tint: Color) {
        self.text = text
        self.tint = tint
    }

    var body: some View {
        Text(text)
            .font(EchoFont.cinzel(14, weight: .regular))
            .tracking(7)
            .foregroundStyle(tint)
            .lineLimit(2)
            .minimumScaleFactor(0.62)
    }
}

private struct PastTextInput: View {
    let placeholder: String
    @Binding var text: String
    var minHeight: CGFloat

    var body: some View {
        TextField(placeholder, text: $text, axis: .vertical)
            .textFieldStyle(.plain)
            .font(.title3)
            .lineSpacing(9)
            .foregroundStyle(.white)
            .tint(EchoColor.gold)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
    }
}

private struct PastPill: View {
    let title: String
    let isSelected: Bool
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .foregroundStyle(isSelected ? tint : EchoColor.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 76)
                .background(
                    Capsule()
                        .fill(isSelected ? tint.opacity(0.13) : Color.white.opacity(0.07))
                )
                .overlay(
                    Capsule()
                        .stroke(isSelected ? tint.opacity(0.70) : Color.white.opacity(0.10), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

private struct PastRoleChip: View {
    let title: String
    let isSelected: Bool
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "person.2")
                    .font(.subheadline)
                Text(title)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .foregroundStyle(isSelected ? tint : EchoColor.textSecondary)
            .padding(.horizontal, 20)
            .frame(height: 70)
            .background(
                Capsule()
                    .fill(isSelected ? tint.opacity(0.14) : Color.white.opacity(0.07))
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? tint.opacity(0.75) : Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct PastVerdictCard: View {
    let title: String
    let symbol: String
    let tint: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 34) {
                Image(systemName: symbol)
                    .font(.system(size: 40, weight: .semibold))
                    .frame(width: 96, height: 96)
                    .foregroundStyle(tint)
                    .background(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(tint.opacity(0.13))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(tint.opacity(0.23), lineWidth: 1)
                    )

                Text(title.uppercased())
                    .font(EchoFont.cinzel(26, weight: .bold))
                    .foregroundStyle(isSelected ? tint : .white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 34)
            .frame(maxWidth: .infinity)
            .frame(height: 164)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(isSelected ? tint.opacity(0.13) : Color.black.opacity(0.70))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(isSelected ? tint.opacity(0.70) : Color.white.opacity(0.10), lineWidth: isSelected ? 1.5 : 1)
            )
            .shadow(color: isSelected ? tint.opacity(0.16) : .clear, radius: 18)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

private struct PastBottomButton: View {
    enum Role {
        case primary
        case secondary
    }

    let title: String
    let role: Role
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(role == .primary && title == title.uppercased() ? EchoFont.cinzel(20, weight: .bold) : .title3.weight(.semibold))
                .tracking(role == .primary && title == title.uppercased() ? 3 : 0)
                .lineLimit(1)
                .minimumScaleFactor(0.58)
                .frame(maxWidth: .infinity)
                .frame(height: 76)
                .foregroundStyle(foreground)
                .background(background)
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(strokeColor, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.58 : 1)
    }

    private var foreground: Color {
        switch role {
        case .primary:
            isDisabled ? Color.white.opacity(0.30) : EchoColor.gold
        case .secondary:
            Color.white.opacity(0.58)
        }
    }

    private var strokeColor: Color {
        switch role {
        case .primary:
            isDisabled ? Color.white.opacity(0.16) : EchoColor.gold.opacity(0.62)
        case .secondary:
            Color.white.opacity(0.13)
        }
    }

    private var background: some ShapeStyle {
        LinearGradient(
            colors: [
                foreground.opacity(role == .primary ? 0.16 : 0.07),
                Color.white.opacity(0.06)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

private struct PastEchoSuccessView: View {
    var body: some View {
        VStack(spacing: 26) {
            ZStack {
                Circle()
                    .stroke(EchoColor.gold.opacity(0.52), lineWidth: 2)
                    .frame(width: 190, height: 190)
                    .shadow(color: EchoColor.gold.opacity(0.24), radius: 30)
                Image(systemName: "sparkles")
                    .font(.system(size: 58, weight: .light))
                    .foregroundStyle(EchoColor.gold)
            }

            Text("ECHO RECORDED")
                .font(EchoFont.cinzel(31, weight: .bold))
                .foregroundStyle(EchoColor.gold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text("A new node grows in your Path Tree. The\nnetwork ripples with your truth.")
                .font(.title3)
                .lineSpacing(8)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.white.opacity(0.62))
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 24)
    }
}
