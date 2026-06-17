import SwiftUI

struct InnerCircleScreen: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @State private var showingAddPerson = false
    @State private var selectedPerson: CirclePerson?

    var body: some View {
        NavigationStack {
            ZStack {
                EchoBackground()
                ScrollView {
                    VStack(spacing: 22) {
                        EchoHeader(
                            eyebrow: "Inner Circle",
                            title: "Your Constellation",
                            trailing: AnyView(
                                Button {
                                    showingAddPerson = true
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.title2.weight(.semibold))
                                        .frame(width: 54, height: 54)
                                        .background(Circle().fill(EchoColor.purple.opacity(0.18)))
                                        .overlay(Circle().stroke(EchoColor.purple.opacity(0.7), lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Add person")
                            )
                        )

                        ConstellationView(people: viewModel.people) { person in
                            selectedPerson = person
                        }
                        .frame(height: 380)

                        if viewModel.people.isEmpty {
                            VStack(spacing: 16) {
                                EmptyAssetView(name: "empty_state_inner_circle", mode: .contain)
                                    .frame(height: 120)
                                Text("Whose lives are linked to yours?")
                                    .font(EchoFont.cinzelText(.title3, weight: .bold))
                                    .foregroundStyle(EchoColor.purple)
                                Text("Add up to 7 closest people manually. No contacts sync, no social networks.")
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(EchoColor.textSecondary)
                                EchoButton(title: "Add First Person", systemImage: "plus", role: .primary(EchoColor.purple)) {
                                    showingAddPerson = true
                                }
                            }
                            .padding(.vertical, 20)
                        } else {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("TAP A PERSON TO EXPLORE")
                                    .font(.caption.monospaced())
                                    .tracking(5)
                                    .foregroundStyle(EchoColor.textSecondary)

                                ForEach(viewModel.people) { person in
                                    PersonRow(person: person, decisions: viewModel.affectedDecisions(for: person.id)) {
                                        selectedPerson = person
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 32)
                }
            }
            .sheet(isPresented: $showingAddPerson) {
                AddPersonForm()
                    .environmentObject(viewModel)
            }
            .sheet(item: $selectedPerson) { person in
                PersonOrbitView(person: person)
                    .environmentObject(viewModel)
            }
        }
    }
}

private struct ConstellationView: View {
    let people: [CirclePerson]
    let onSelect: (CirclePerson) -> Void

    var body: some View {
        GeometryReader { proxy in
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            ZStack {
                ForEach([0.32, 0.52, 0.72], id: \.self) { scale in
                    Circle()
                        .stroke(style: StrokeStyle(lineWidth: 1, dash: [8, 10]))
                        .foregroundStyle(Color.white.opacity(0.10))
                        .frame(width: proxy.size.width * scale, height: proxy.size.width * scale)
                        .position(center)
                }

                Circle()
                    .fill(EchoColor.cyan.opacity(0.20))
                    .frame(width: 72, height: 72)
                    .shadow(color: EchoColor.cyan, radius: 30)
                    .overlay(Text("ME").font(EchoFont.cinzelText(.headline, weight: .bold)).foregroundStyle(EchoColor.cyan))
                    .position(center)

                ForEach(Array(people.enumerated()), id: \.element.id) { index, person in
                    let angle = CGFloat(index) / CGFloat(max(people.count, 1)) * .pi * 2 - .pi / 2
                    let radius = min(proxy.size.width, proxy.size.height) * 0.34
                    let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)

                    Path { path in
                        path.move(to: center)
                        path.addLine(to: point)
                    }
                    .stroke(Color(hex: person.accentHex).opacity(0.38), lineWidth: 1)

                    Button {
                        onSelect(person)
                    } label: {
                        VStack(spacing: 4) {
                            PersonGlyph(person: person, size: 58)
                            Text(person.name)
                                .font(.caption)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .foregroundStyle(Color(hex: person.accentHex))
                        }
                    }
                    .buttonStyle(.plain)
                    .position(point)
                }
            }
        }
    }
}

private struct PersonRow: View {
    let person: CirclePerson
    let decisions: [DestinyDecision]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                PersonGlyph(person: person, size: 66)
                VStack(alignment: .leading, spacing: 4) {
                    Text(person.name)
                        .font(EchoFont.cinzelText(.title3, weight: .bold))
                        .foregroundStyle(.white)
                    Text("\(person.role) • \(decisions.count) shared decisions")
                        .font(.callout)
                        .foregroundStyle(EchoColor.textSecondary)
                        .lineLimit(2)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("⚡ \(70 + min(decisions.count * 6, 28))")
                        .font(.title3.monospaced().weight(.bold))
                        .foregroundStyle(Color(hex: person.accentHex))
                    Image(systemName: "chevron.right")
                        .foregroundStyle(EchoColor.textSecondary)
                }
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 24).fill(EchoColor.panel))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color(hex: person.accentHex).opacity(0.22), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

private struct PersonGlyph: View {
    let person: CirclePerson
    var size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: person.accentHex).opacity(0.12))
            Text(person.initials)
                .font(EchoFont.cinzel(max(14, size * 0.34), weight: .bold))
                .foregroundStyle(Color(hex: person.accentHex))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(width: size, height: size)
        .overlay(Circle().stroke(Color(hex: person.accentHex), lineWidth: 2))
        .shadow(color: Color(hex: person.accentHex).opacity(0.12), radius: 10)
        .accessibilityLabel("\(person.name), \(person.role)")
    }
}

private struct AddPersonForm: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    @State private var name = ""
    @State private var role = ""
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                EchoBackground()
                VStack(spacing: 18) {
                    EchoHeader(eyebrow: "Inner Circle", title: "Add to Your Circle", backAction: { dismiss() })

                    EchoPanel(tint: EchoColor.cyan) {
                        VStack(spacing: 16) {
                            EchoTextField(title: "Name", text: $name, axis: .horizontal)
                                .focused($focused)
                            EchoTextField(title: "Role, e.g. Best Friend, Colleague, Therapist", text: $role, axis: .horizontal)
                                .focused($focused)

                            if let validationMessage {
                                Text(validationMessage)
                                    .font(.callout)
                                    .foregroundStyle(EchoColor.red)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            HStack(spacing: 14) {
                                EchoButton(title: "Cancel", role: .secondary) {
                                    dismiss()
                                }
                                EchoButton(title: "Add Person", systemImage: "person.badge.plus", role: .primary(EchoColor.cyan)) {
                                    save()
                                }
                            }
                        }
                    }
                    Spacer()
                }
                .padding(20)
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focused = false }
                }
            }
        }
    }

    private func save() {
        guard viewModel.people.count < 7 else {
            validationMessage = "Your inner circle can hold up to 7 closest people."
            return
        }
        guard !name.trimmed.isEmpty, !role.trimmed.isEmpty else {
            validationMessage = "Add both a name and a role."
            return
        }
        viewModel.addPerson(name: name, role: role)
        dismiss()
    }
}

private struct PersonOrbitView: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    let person: CirclePerson

    var body: some View {
        ZStack {
            EchoBackground()
            ScrollView {
                VStack(spacing: 18) {
                    EchoHeader(eyebrow: "Inner Circle", title: person.name, backAction: { dismiss() })
                    EchoPanel(tint: Color(hex: person.accentHex)) {
                        HStack(spacing: 18) {
                            PersonGlyph(person: person, size: 82)
                            VStack(alignment: .leading, spacing: 6) {
                                Text(person.name)
                                    .font(EchoFont.cinzelText(.title2, weight: .bold))
                                    .foregroundStyle(.white)
                                Text(person.role)
                                    .foregroundStyle(EchoColor.textSecondary)
                                Text("⚡ \(70 + min(viewModel.affectedDecisions(for: person.id).count * 6, 28)) influence")
                                    .font(.callout.monospaced())
                                    .foregroundStyle(Color(hex: person.accentHex))
                            }
                            Spacer()
                        }
                    }

                    let decisions = viewModel.affectedDecisions(for: person.id)
                    if decisions.isEmpty {
                        Text("No connected decisions yet. Select this person in a reflection to show their orbit here.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(EchoColor.textSecondary)
                            .padding(.top, 30)
                    } else {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("CONNECTED DECISIONS")
                                .font(.caption.monospaced())
                                .tracking(5)
                                .foregroundStyle(EchoColor.textSecondary)
                            ForEach(decisions) { decision in
                                EchoPanel(tint: decision.displayVerdict == .wrong ? EchoColor.red : EchoColor.gold) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(decision.title)
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                        Text(decision.past?.ripple ?? decision.future?.ripple ?? "")
                                            .foregroundStyle(EchoColor.textSecondary)
                                            .lineLimit(3)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
    }
}
