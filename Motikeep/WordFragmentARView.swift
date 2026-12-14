import SwiftUI
import SwiftData
import RealityKit
import ARKit
import QuartzCore

enum WordRarity: String, CaseIterable, Hashable {
    case common = "ふつう"
    case uncommon = "珍しい"
    case rare = "レア"
    case epic = "超レア"
    case legendary = "伝説"

    var color: Color {
        switch self {
        case .common:
            return .gray
        case .uncommon:
            return .mint
        case .rare:
            return .cyan
        case .epic:
            return .purple
        case .legendary:
            return .yellow
        }
    }
}

private enum WordRainColor: CaseIterable, Hashable {
    case orange
    case blue
    case purple
    case pink

    var color: Color {
        switch self {
        case .orange:
            return Color(red: 1.0, green: 160 / 255, blue: 50 / 255)
        case .blue:
            return .blue
        case .purple:
            return .purple
        case .pink:
            return .pink
        }
    }

    var uiColor: UIColor {
        switch self {
        case .orange:
            return UIColor(red: 1.0, green: 160 / 255, blue: 50 / 255, alpha: 1)
        case .blue:
            return .systemBlue
        case .purple:
            return .systemPurple
        case .pink:
            return .systemPink
        }
    }

    var particleRadius: Float {
        switch self {
        case .orange:
            return 0.026
        case .blue, .pink:
            return 0.022
        case .purple:
            return 0.024
        }
    }

    var lightIntensity: Float {
        switch self {
        case .orange:
            return 1_250
        case .blue, .pink:
            return 1_050
        case .purple:
            return 1_150
        }
    }

    static func forMemo(_ memo: Memo) -> WordRainColor {
        if memo.content.hasPrefix("質問・相談") {
            return .orange
        }
        if memo.content.hasPrefix("返信") {
            return .blue
        }
        if memo.content.hasPrefix("悩み広場から拾った言葉") || memo.content.hasPrefix("言葉のかけら") {
            return .purple
        }
        return .pink
    }
}

private struct WordRainMemo: Identifiable {
    let id: String
    let word: String
    let memo: Memo
    let color: WordRainColor
}

struct WordFragmentARSourceView: View {
    @Query(sort: \Memo.date, order: .reverse)
    private var memos: [Memo]

    var body: some View {
        WordboxARScreen(memos: memos)
    }
}

struct WordboxARScreen: View {
    @Environment(\.dismiss) private var dismiss

    let memos: [Memo]

    @State private var selectedItem: WordRainMemo?

    private var rainItems: [WordRainMemo] {
        let copiesPerMemo = max(1, min(8, Int(ceil(20.0 / Double(max(memos.count, 1))))))

        return memos.enumerated().flatMap { memoIndex, memo in
            let title = memo.title.trimmingCharacters(in: .whitespacesAndNewlines)
            return (0..<copiesPerMemo).map { copyIndex in
                makeItem(
                    word: title.isEmpty ? "無題" : title,
                    memo: memo,
                    index: memoIndex * copiesPerMemo + copyIndex
                )
            }
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            WordRainARView(items: rainItems) { item in
                selectedItem = item
            }
            .ignoresSafeArea()

            VStack(spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Wordbox AR")
                            .font(.title2.bold())
                            .foregroundStyle(.white)

                        Text("記憶の粒の雨")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.82))
                    }

                    Spacer()

                    Button("閉じる") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(WordRainColor.orange.color)
                }
                .padding(.horizontal)
                .padding(.top, 8)

                Spacer()

                Text(rainItems.isEmpty ? "先にWordboxへ記録を追加してください" : "降ってくる粒をタップすると、記録の詳細を見られます")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.94))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .frame(maxWidth: .infinity)
                    .background(.black.opacity(0.62), in: RoundedRectangle(cornerRadius: 18))
                    .padding(.horizontal)
                    .padding(.bottom, 12)
            }
        }
        .sheet(item: $selectedItem) { item in
            WordRainMemoDetail(item: item)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func makeItem(word: String, memo: Memo, index: Int) -> WordRainMemo {
        WordRainMemo(
            id: "\(ObjectIdentifier(memo))-\(index)-\(word)",
            word: word,
            memo: memo,
            color: WordRainColor.forMemo(memo)
        )
    }
}

private struct WordRainMemoDetail: View {
    let item: WordRainMemo

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Capsule()
                .fill(.secondary.opacity(0.35))
                .frame(width: 38, height: 5)
                .frame(maxWidth: .infinity)

            HStack(spacing: 12) {
                Image(systemName: "sparkle")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(item.color.color, in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text("降ってきた言葉")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(item.color.color)

                    Text("「\(item.word)」")
                        .font(.title2.bold())
                        .lineLimit(2)
                }
            }

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("詳細")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(item.color.color)

                    Text(item.memo.content.isEmpty ? "本文なし" : item.memo.content)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)

                    Text(item.memo.date, format: .dateTime.year().month().day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(24)
    }
}

private struct WordRainARView: UIViewRepresentable {
    let items: [WordRainMemo]
    let onPick: (WordRainMemo) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(items: items, onPick: onPick)
    }

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        arView.automaticallyConfigureSession = false
        arView.session.delegate = context.coordinator
        context.coordinator.arView = arView

        let tapGesture = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.didTap(_:))
        )
        arView.addGestureRecognizer(tapGesture)

        context.coordinator.startSession()
        return arView
    }

    func updateUIView(_ arView: ARView, context: Context) {
        context.coordinator.updateItems(items)
    }

    static func dismantleUIView(_ arView: ARView, coordinator: Coordinator) {
        arView.session.pause()
        coordinator.stopRainAnimation()
    }

    final class Coordinator: NSObject, ARSessionDelegate {
        weak var arView: ARView?

        private var items: [WordRainMemo]
        private let onPick: (WordRainMemo) -> Void
        private var placedItemIDs = Set<String>()
        private var itemEntities: [String: Entity] = [:]
        private var itemAnchor: AnchorEntity?
        private var fallSpeeds: [String: Float] = [:]
        private var lastRainTimestamp: TimeInterval?
        private var displayLink: CADisplayLink?

        init(items: [WordRainMemo], onPick: @escaping (WordRainMemo) -> Void) {
            self.items = items
            self.onPick = onPick
        }

        func updateItems(_ items: [WordRainMemo]) {
            guard self.items.map(\.id) != items.map(\.id) else { return }

            self.items = items
            guard let itemAnchor else { return }

            let itemIDs = Set(items.map(\.id))
            for itemID in placedItemIDs.subtracting(itemIDs) {
                itemEntities[itemID]?.removeFromParent()
                itemEntities[itemID] = nil
                fallSpeeds[itemID] = nil
                placedItemIDs.remove(itemID)
            }

            for (index, item) in items.enumerated() where !placedItemIDs.contains(item.id) {
                addItem(item, index: index, to: itemAnchor)
            }
        }

        func startSession() {
            guard let arView, ARWorldTrackingConfiguration.isSupported else { return }

            let configuration = ARWorldTrackingConfiguration()
            configuration.planeDetection = []
            configuration.environmentTexturing = .automatic
            arView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])

            let displayLink = CADisplayLink(target: self, selector: #selector(updateRain))
            displayLink.add(to: .main, forMode: .common)
            self.displayLink = displayLink
        }

        func session(_ session: ARSession, didUpdate frame: ARFrame) {
            guard case .normal = frame.camera.trackingState else { return }

            if let itemAnchor {
                itemAnchor.transform.matrix = frame.camera.transform
                return
            }

            placeItems(at: frame.camera.transform, startTime: CACurrentMediaTime())
        }

        @objc private func updateRain() {
            guard itemAnchor != nil else { return }

            let currentTimestamp = CACurrentMediaTime()
            let previousTimestamp = lastRainTimestamp ?? currentTimestamp
            let deltaTime = Float(min(max(currentTimestamp - previousTimestamp, 0), 0.05))
            lastRainTimestamp = currentTimestamp

            for (itemID, entity) in itemEntities {
                guard let speed = fallSpeeds[itemID] else { continue }

                var position = entity.position
                position.y += speed * deltaTime

                if position.y > 0.18 {
                    position.y = entryY()
                }
                entity.position = position
            }
        }

        func stopRainAnimation() {
            displayLink?.invalidate()
            displayLink = nil
        }

        @objc
        func didTap(_ gesture: UITapGestureRecognizer) {
            guard let arView else { return }
            let location = gesture.location(in: arView)
            guard var hitEntity = arView.entity(at: location) else { return }

            while true {
                if let itemID = itemID(from: hitEntity),
                   let item = items.first(where: { $0.id == itemID }) {
                    respawnItem(itemID)
                    onPick(item)
                    return
                }

                guard let parent = hitEntity.parent else { return }
                hitEntity = parent
            }
        }

        private func placeItems(at cameraTransform: simd_float4x4, startTime: TimeInterval) {
            guard let arView else { return }

            let anchor = AnchorEntity(world: cameraTransform)
            arView.scene.addAnchor(anchor)
            itemAnchor = anchor
            lastRainTimestamp = startTime

            for (index, item) in items.enumerated() {
                addItem(item, index: index, to: anchor)
            }
        }

        private func addItem(_ item: WordRainMemo, index: Int, to anchor: AnchorEntity) {
            guard !placedItemIDs.contains(item.id) else { return }

            let itemEntity = makeItemEntity(item, index: index)
            anchor.addChild(itemEntity)

            placedItemIDs.insert(item.id)
            itemEntities[item.id] = itemEntity
            fallSpeeds[item.id] = Float.random(in: 0.35...0.75)
        }

        private func respawnItem(_ itemID: String) {
            guard let anchor = itemAnchor,
                  let item = items.first(where: { $0.id == itemID }) else { return }

            itemEntities[itemID]?.removeFromParent()
            itemEntities[itemID] = nil
            fallSpeeds[itemID] = nil
            placedItemIDs.remove(itemID)

            addItem(item, index: Int.random(in: 0..<max(items.count, 1)), to: anchor)
        }

        private func makeItemEntity(_ item: WordRainMemo, index: Int) -> Entity {
            let root = Entity()
            root.name = "word-rain-\(item.id)"

            let light = Entity()
            light.name = "word-rain-light"
            light.components.set(
                PointLightComponent(
                    cgColor: item.color.uiColor.cgColor,
                    intensity: item.color.lightIntensity,
                    attenuationRadius: 1.25
                )
            )
            root.addChild(light)

            var particleMaterial = UnlitMaterial(applyPostProcessToneMap: false)
            var particleColor = particleMaterial.color
            particleColor.__tint = item.color.uiColor.withAlphaComponent(0.94).cgColor
            particleMaterial.color = particleColor
            particleMaterial.blending = .transparent(opacity: 0.94)

            let particle = ModelEntity(
                mesh: .generateSphere(radius: item.color.particleRadius),
                materials: [particleMaterial]
            )
            particle.name = "word-rain-particle"
            root.addChild(particle)
            root.components.set(
                CollisionComponent(shapes: [.generateSphere(radius: 0.12)])
            )

            root.position = entryPosition(for: index)
            return root
        }

        private func entryPosition(for _: Int = 0) -> SIMD3<Float> {
            let angle = Float.random(in: 0..<(Float.pi * 2))
            let ring = Float.random(in: 0.55...1.45)
            return SIMD3<Float>(
                cos(angle) * ring,
                entryY(),
                sin(angle) * ring
            )
        }

        private func entryY() -> Float {
            -Float.random(in: 1.25...2.35)
        }

        private func itemID(from entity: Entity) -> String? {
            let prefix = "word-rain-"
            guard entity.name.hasPrefix(prefix) else { return nil }
            return String(entity.name.dropFirst(prefix.count))
        }
    }
}
