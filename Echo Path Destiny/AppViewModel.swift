import Combine
import Foundation

@MainActor
final class AppViewModel: ObservableObject {
    enum LoadState: Equatable {
        case loading
        case ready
        case failed(String)
    }

    @Published private(set) var state = EchoAppState()
    @Published private(set) var loadState: LoadState = .loading
    @Published var bannerMessage: String?

    private let store: EchoStateStoring
    private var saveTask: Task<Void, Never>?
    private var positionSaveTask: Task<Void, Never>?

    init(store: EchoStateStoring) {
        self.store = store
    }

    var people: [CirclePerson] { state.people }
    var decisions: [DestinyDecision] { state.decisions }
    var nodePositions: [UUID: EchoNodePosition] { state.nodePositions }

    func load() {
        Task {
            do {
                state = try await store.load()
                loadState = .ready
            } catch {
                loadState = .failed("Could not load your saved path. You can keep using the app and try again later.")
            }
        }
    }

    func retryLoad() {
        loadState = .loading
        load()
    }

    func addPerson(name: String, role: String) {
        let person = CirclePerson(
            name: name.trimmed,
            role: role.trimmed,
            photoData: nil,
            accentHex: Self.palette[state.people.count % Self.palette.count]
        )
        state.people.append(person)
        persist(success: "Person added to your circle.")
    }

    func addPastReflection(title: String, category: LifeCategory, before: String, after: String, affected: [UUID], ripple: String, verdict: DecisionVerdict) {
        let item = DestinyDecision(
            kind: .past,
            title: title.trimmed,
            category: category,
            year: Calendar.current.component(.year, from: Date()),
            past: PastReflection(beforeSelf: before.trimmed, afterSelf: after.trimmed, affectedPeople: affected, ripple: ripple.trimmed, verdict: verdict),
            future: nil
        )
        state.decisions.append(item)
        state.nodePositions[item.id] = defaultPosition(for: state.decisions.count - 1)
        state.dismissedPathTip = true
        persist(success: "Echo recorded.")
    }

    @discardableResult
    func addFutureCrossroads(title: String, pragmatic: String, emotion: String, ripple: String, backupPlan: String, coolingHours: Int) -> UUID {
        let item = DestinyDecision(
            kind: .future,
            title: title.trimmed,
            category: nil,
            year: Calendar.current.component(.year, from: Date()),
            past: nil,
            future: FutureCrossroads(
                pragmatic: pragmatic.trimmed,
                emotion: emotion.trimmed,
                ripple: ripple.trimmed,
                backupPlan: backupPlan.trimmed,
                coolingHours: coolingHours,
                coolingStartedAt: Date(),
                finalDecision: nil
            )
        )
        state.decisions.append(item)
        state.nodePositions[item.id] = defaultPosition(for: state.decisions.count - 1)
        state.dismissedPathTip = true
        persist(success: "Cooling period started.")
        return item.id
    }

    func confirmFuture(decisionID: UUID, finalDecision: String) {
        guard let index = state.decisions.firstIndex(where: { $0.id == decisionID }) else { return }
        state.decisions[index].future?.finalDecision = finalDecision.trimmed
        persist(success: "Path confirmed.")
    }

    func dismissPathTip() {
        state.dismissedPathTip = true
        persist(success: nil)
    }

    func affectedDecisions(for personID: UUID) -> [DestinyDecision] {
        state.decisions.filter { decision in
            decision.past?.affectedPeople.contains(personID) == true ||
            decision.future?.ripple.localizedCaseInsensitiveContains(personName(for: personID)) == true
        }
    }

    func personName(for id: UUID) -> String {
        state.people.first(where: { $0.id == id })?.name ?? "Unknown"
    }

    func updateNodePositions(_ positions: [UUID: EchoNodePosition]) {
        var didChange = false
        for (id, position) in positions {
            guard state.decisions.contains(where: { $0.id == id }) else { continue }
            if state.nodePositions[id] != position {
                state.nodePositions[id] = position
                didChange = true
            }
        }
        guard didChange else { return }
        positionSaveTask?.cancel()
        let snapshot = state
        positionSaveTask = Task {
            try? await Task.sleep(for: .milliseconds(450))
            do {
                try await store.save(snapshot)
            } catch {
                bannerMessage = "Could not save the latest graph layout."
            }
        }
    }

    private func persist(success: String?) {
        saveTask?.cancel()
        let snapshot = state
        saveTask = Task {
            do {
                try await store.save(snapshot)
                if let success {
                    bannerMessage = success
                }
            } catch {
                bannerMessage = "Could not save changes. Your latest edit may not persist after closing the app."
            }
        }
    }

    private func defaultPosition(for index: Int) -> EchoNodePosition {
        let angle = Double(index) / Double(max(state.decisions.count, 1)) * Double.pi * 2 - Double.pi / 2
        let distance = 230.0 + Double(index % 4) * 46.0
        return EchoNodePosition(x: cos(angle) * distance, y: sin(angle) * distance)
    }

    private static let palette = ["#9B6CFF", "#F64D35", "#FFC247", "#2FC4FF", "#00D7F5", "#55A3FF", "#00D1A7"]
}

extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
