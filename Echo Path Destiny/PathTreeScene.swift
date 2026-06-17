import SpriteKit
import SwiftUI

final class PathTreeScene: SKScene {
    private struct DecisionParticle {
        let id: UUID
        let node: SKNode
        var velocity: CGVector
    }

    private let contentNode = SKNode()
    private let edgeLayer = SKNode()
    private let personEdgeLayer = SKNode()
    private let nodeLayer = SKNode()
    private let fixedLayer = SKNode()

    private var decisionParticles: [UUID: DecisionParticle] = [:]
    private var personNodes: [UUID: SKNode] = [:]
    private var centerNode = SKNode()
    private var decisions: [DestinyDecision] = []
    private var people: [CirclePerson] = []
    private var lastTouchPoint: CGPoint?
    private var draggedDecisionID: UUID?
    private var didPanOrDrag = false
    private var selectionHandler: ((UUID) -> Void)?
    private var positionChangeHandler: (([UUID: EchoNodePosition]) -> Void)?
    private var didMoveSinceLastPositionReport = false

    override init(size: CGSize) {
        super.init(size: size)
        commonInit()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        commonInit()
    }

    private func commonInit() {
        scaleMode = .resizeFill
        backgroundColor = .clear
        physicsWorld.gravity = .zero
        addChild(contentNode)
        contentNode.addChild(edgeLayer)
        contentNode.addChild(personEdgeLayer)
        contentNode.addChild(fixedLayer)
        contentNode.addChild(nodeLayer)
    }

    func configure(
        decisions: [DestinyDecision],
        people: [CirclePerson],
        savedPositions: [UUID: EchoNodePosition],
        onPositionsChanged: @escaping ([UUID: EchoNodePosition]) -> Void,
        onSelect: @escaping (UUID) -> Void
    ) {
        selectionHandler = onSelect
        positionChangeHandler = onPositionsChanged
        self.decisions = decisions
        self.people = people
        decisionParticles.removeAll()
        personNodes.removeAll()
        edgeLayer.removeAllChildren()
        personEdgeLayer.removeAllChildren()
        nodeLayer.removeAllChildren()
        fixedLayer.removeAllChildren()

        contentNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
        contentNode.setScale(1)

        centerNode = glowingNode(title: "ME", radius: 34, color: .cyan, subtitle: "Now")
        centerNode.position = .zero
        fixedLayer.addChild(centerNode)
        addOrbitRings()
        addPeople()
        addDecisions(savedPositions: savedPositions)
        redrawEdges()
        publishPositions()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if oldSize != size {
            contentNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
        }
    }

    override func update(_ currentTime: TimeInterval) {
        applySoftPhysics()
        redrawEdges()
        if didMoveSinceLastPositionReport {
            publishPositions()
            didMoveSinceLastPositionReport = false
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let scenePoint = touches.first?.location(in: self) else { return }
        lastTouchPoint = scenePoint
        didPanOrDrag = false

        let localPoint = convert(scenePoint, to: contentNode)
        if let selected = decisionNode(at: localPoint) {
            draggedDecisionID = selected
            decisionParticles[selected]?.velocity = .zero
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let current = touches.first?.location(in: self), let previous = lastTouchPoint else { return }
        let delta = CGPoint(x: current.x - previous.x, y: current.y - previous.y)
        if hypot(delta.x, delta.y) > 1.5 {
            didPanOrDrag = true
        }

        if let draggedDecisionID, var particle = decisionParticles[draggedDecisionID] {
            let localPoint = convert(current, to: contentNode)
            particle.node.position = localPoint
            particle.velocity = .zero
            decisionParticles[draggedDecisionID] = particle
            didMoveSinceLastPositionReport = true
        } else {
            contentNode.position = CGPoint(x: contentNode.position.x + delta.x, y: contentNode.position.y + delta.y)
        }

        lastTouchPoint = current
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer {
            draggedDecisionID = nil
            lastTouchPoint = nil
        }
        guard let scenePoint = touches.first?.location(in: self), !didPanOrDrag else { return }
        let localPoint = convert(scenePoint, to: contentNode)
        guard let selected = decisionNode(at: localPoint) else { return }
        selectionHandler?(selected)
    }

    func zoom(by delta: CGFloat) {
        let nextScale = min(max(contentNode.xScale * delta, 0.55), 2.4)
        contentNode.setScale(nextScale)
    }

    private func addOrbitRings() {
        for index in 1...3 {
            let radius = CGFloat(index) * 76
            let ring = SKShapeNode(circleOfRadius: radius)
            ring.strokeColor = UIColor.cyan.withAlphaComponent(0.12)
            ring.lineWidth = index == 2 ? 1.2 : 0.8
            ring.glowWidth = index == 2 ? 2 : 0
            edgeLayer.addChild(ring)
        }
    }

    private func addPeople() {
        guard !people.isEmpty else { return }
        let radius: CGFloat = 128
        for (index, person) in people.enumerated() {
            let angle = CGFloat(index) / CGFloat(max(people.count, 1)) * CGFloat.pi * 2 - .pi / 2
            let point = CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
            let node = glowingNode(title: person.initials, radius: 25, color: UIColor(Color(hex: person.accentHex)), subtitle: nil)
            node.position = point
            node.name = "person"
            node.userData = ["id": person.id.uuidString, "fixed": true]
            fixedLayer.addChild(node)
            personNodes[person.id] = node
        }
    }

    private func addDecisions(savedPositions: [UUID: EchoNodePosition]) {
        guard !decisions.isEmpty else { return }
        let baseRadius: CGFloat = 230
        for (index, decision) in decisions.enumerated() {
            let angle = CGFloat(index) / CGFloat(max(decisions.count, 1)) * CGFloat.pi * 2 - .pi / 2
            let distance = baseRadius + CGFloat(index % 4) * 46
            let fallbackPoint = CGPoint(x: cos(angle) * distance, y: sin(angle) * distance)
            let point = savedPositions[decision.id].map { CGPoint(x: $0.x, y: $0.y) } ?? fallbackPoint
            let color = color(for: decision)
            let node = glowingNode(title: shortTitle(decision.title), radius: decision.kind == .future ? 34 : 30, color: color, subtitle: "\(decision.year)")
            node.position = point
            node.name = "decision"
            node.userData = ["id": decision.id.uuidString]
            nodeLayer.addChild(node)
            decisionParticles[decision.id] = DecisionParticle(id: decision.id, node: node, velocity: .zero)
        }
    }

    private func applySoftPhysics() {
        guard !decisionParticles.isEmpty else { return }
        let ids = Array(decisionParticles.keys)
        var updates = decisionParticles

        for id in ids {
            guard var particle = updates[id] else { continue }
            if draggedDecisionID == id {
                particle.velocity = .zero
                updates[id] = particle
                continue
            }

            var force = CGVector.zero

            for otherID in ids where otherID != id {
                guard let other = updates[otherID] else { continue }
                force = force + repulsion(from: other.node.position, to: particle.node.position, desiredDistance: 92, strength: 28)
            }

            for person in personNodes.values {
                force = force + repulsion(from: person.position, to: particle.node.position, desiredDistance: 88, strength: 18)
            }

            particle.velocity = (particle.velocity + force).limited(to: 5.2) * 0.88
            if abs(particle.velocity.dx) > 0.01 || abs(particle.velocity.dy) > 0.01 {
                particle.node.position = CGPoint(
                    x: particle.node.position.x + particle.velocity.dx,
                    y: particle.node.position.y + particle.velocity.dy
                )
                didMoveSinceLastPositionReport = true
            }
            updates[id] = particle
        }

        decisionParticles = updates
    }

    private func publishPositions() {
        let positions = decisionParticles.reduce(into: [UUID: EchoNodePosition]()) { result, entry in
            result[entry.key] = EchoNodePosition(
                x: Double(entry.value.node.position.x),
                y: Double(entry.value.node.position.y)
            )
        }
        positionChangeHandler?(positions)
    }

    private func repulsion(from source: CGPoint, to target: CGPoint, desiredDistance: CGFloat, strength: CGFloat) -> CGVector {
        let dx = target.x - source.x
        let dy = target.y - source.y
        let distance = max(1, hypot(dx, dy))
        guard distance < desiredDistance else { return .zero }
        let amount = (desiredDistance - distance) / desiredDistance * strength / distance
        return CGVector(dx: dx * amount, dy: dy * amount)
    }

    private func redrawEdges() {
        edgeLayer.removeAllChildren()
        personEdgeLayer.removeAllChildren()
        addOrbitRings()

        for decision in decisions {
            guard let particle = decisionParticles[decision.id] else { continue }
            addThread(from: .zero, to: particle.node.position, color: color(for: decision), parent: edgeLayer, alpha: 0.34, width: 0.85)

            for personID in connectedPeople(for: decision) {
                guard let person = people.first(where: { $0.id == personID }), let personNode = personNodes[personID] else { continue }
                addThread(from: particle.node.position, to: personNode.position, color: UIColor(Color(hex: person.accentHex)), parent: personEdgeLayer, alpha: 0.30, width: 0.7)
            }
        }
    }

    private func connectedPeople(for decision: DestinyDecision) -> [UUID] {
        var ids = decision.past?.affectedPeople ?? []
        if let ripple = decision.future?.ripple {
            ids.append(contentsOf: people.filter { ripple.localizedCaseInsensitiveContains($0.name) }.map(\.id))
        }
        return Array(Set(ids))
    }

    private func addThread(from start: CGPoint, to end: CGPoint, color: UIColor, parent: SKNode, alpha: CGFloat, width: CGFloat) {
        let path = CGMutablePath()
        path.move(to: start)
        let control = CGPoint(
            x: (start.x + end.x) / 2 + (end.y - start.y) * 0.12,
            y: (start.y + end.y) / 2 - (end.x - start.x) * 0.12
        )
        path.addQuadCurve(to: end, control: control)

        let line = SKShapeNode(path: path)
        line.strokeColor = color.withAlphaComponent(alpha)
        line.lineWidth = width
        line.glowWidth = 1.2
        line.lineCap = .round
        parent.addChild(line)
    }

    private func decisionNode(at point: CGPoint) -> UUID? {
        let candidates = nodeLayer.nodes(at: point)
        guard
            let selected = candidates.first(where: { $0.name == "decision" || $0.parent?.name == "decision" }),
            let container = selected.name == "decision" ? selected : selected.parent,
            let rawID = container.userData?["id"] as? String
        else { return nil }
        return UUID(uuidString: rawID)
    }

    private func glowingNode(title: String, radius: CGFloat, color: UIColor, subtitle: String?) -> SKNode {
        let container = SKNode()

        let halo = SKShapeNode(circleOfRadius: radius * 1.46)
        halo.fillColor = color.withAlphaComponent(0.10)
        halo.strokeColor = color.withAlphaComponent(0.16)
        halo.lineWidth = 0.8
        halo.glowWidth = 6
        container.addChild(halo)

        let circle = SKShapeNode(circleOfRadius: radius)
        circle.fillColor = UIColor.black.withAlphaComponent(0.62)
        circle.strokeColor = color
        circle.lineWidth = 2
        circle.glowWidth = 5
        container.addChild(circle)

        let label = SKLabelNode(text: title)
        label.fontName = "Cinzel-Regular"
        label.fontSize = min(18, radius * 0.42)
        label.fontColor = color
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.position = CGPoint(x: 0, y: subtitle == nil ? 0 : 4)
        container.addChild(label)

        if let subtitle {
            let sub = SKLabelNode(text: subtitle)
            sub.fontName = "Menlo"
            sub.fontSize = 8
            sub.fontColor = color.withAlphaComponent(0.75)
            sub.verticalAlignmentMode = .center
            sub.horizontalAlignmentMode = .center
            sub.position = CGPoint(x: 0, y: -radius - 11)
            container.addChild(sub)
        }

        let pulse = SKAction.sequence([
            .scale(to: 1.04, duration: 1.8),
            .scale(to: 1.0, duration: 1.8)
        ])
        container.run(.repeatForever(pulse))
        return container
    }

    private func color(for decision: DestinyDecision) -> UIColor {
        switch decision.displayVerdict {
        case .right, .confirmed:
            UIColor(red: 1.0, green: 0.72, blue: 0.20, alpha: 1)
        case .wrong:
            UIColor(red: 1.0, green: 0.28, blue: 0.18, alpha: 1)
        case .mixed:
            decision.kind == .future
                ? UIColor(red: 0.58, green: 0.36, blue: 1.0, alpha: 1)
                : UIColor(red: 0.26, green: 0.60, blue: 1.0, alpha: 1)
        }
    }

    private func shortTitle(_ title: String) -> String {
        if title.count <= 12 { return title }
        return String(title.prefix(10)) + "..."
    }
}

private extension CGVector {
    static func + (lhs: CGVector, rhs: CGVector) -> CGVector {
        CGVector(dx: lhs.dx + rhs.dx, dy: lhs.dy + rhs.dy)
    }

    static func * (lhs: CGVector, rhs: CGFloat) -> CGVector {
        CGVector(dx: lhs.dx * rhs, dy: lhs.dy * rhs)
    }

    func limited(to maximum: CGFloat) -> CGVector {
        let length = hypot(dx, dy)
        guard length > maximum, length > 0 else { return self }
        let scale = maximum / length
        return CGVector(dx: dx * scale, dy: dy * scale)
    }
}

struct PathTreeSpriteView: View {
    let decisions: [DestinyDecision]
    let people: [CirclePerson]
    let savedPositions: [UUID: EchoNodePosition]
    let onPositionsChanged: ([UUID: EchoNodePosition]) -> Void
    let onSelect: (UUID) -> Void

    @State private var scene = PathTreeScene(size: CGSize(width: 390, height: 620))

    var body: some View {
        SpriteView(scene: scene, options: [.allowsTransparency])
            .background(Color.clear)
            .gesture(
                MagnificationGesture()
                    .onChanged { value in
                        scene.zoom(by: max(0.98, min(value, 1.02)))
                    }
            )
            .onAppear {
                scene.configure(
                    decisions: decisions,
                    people: people,
                    savedPositions: savedPositions,
                    onPositionsChanged: onPositionsChanged,
                    onSelect: onSelect
                )
            }
            .onChange(of: decisions) { _, newValue in
                scene.configure(
                    decisions: newValue,
                    people: people,
                    savedPositions: savedPositions,
                    onPositionsChanged: onPositionsChanged,
                    onSelect: onSelect
                )
            }
            .onChange(of: people) { _, newValue in
                scene.configure(
                    decisions: decisions,
                    people: newValue,
                    savedPositions: savedPositions,
                    onPositionsChanged: onPositionsChanged,
                    onSelect: onSelect
                )
            }
            .accessibilityLabel("Interactive path tree")
    }
}
