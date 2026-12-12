import SwiftUI
import RealityKit
import ARKit
import QuartzCore

struct WordFragment: Identifiable, Hashable {
    let id: String
    let text: String
    let isDemo: Bool
}

enum WordFragmentFactory {
    static func make(from posts: [Mynayami]) -> [WordFragment] {
        let sourceTexts = posts.flatMap { post in
            post.replies.map(\.text)
        }

        var usedTexts = Set<String>()
        let fragments = sourceTexts.compactMap { extract(from: $0) }.filter { text in
            usedTexts.insert(text).inserted
        }.enumerated().map { index, text in
            WordFragment(id: "community-\(index)-\(text)", text: text, isDemo: false)
        }

        if !fragments.isEmpty {
            return Array(fragments.prefix(8))
        }

        return []
    }

    private static func extract(from text: String) -> String? {
        let normalized = text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        let separators: Set<Character> = ["。", ".", "!", "！", "?", "？", "、", ",", "，"]
        let phrase = normalized
            .split(whereSeparator: separators.contains)
            .map(String.init)
            .first { candidate in
                let count = candidate.count
                return (4...16).contains(count)
            }

        if let phrase {
            return phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        guard normalized.count >= 4 else { return nil }
        return String(normalized.prefix(16)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct WordFragmentARSourceView: View {
    @StateObject private var viewModel = NayamiViewModel()

    var body: some View {
        WordFragmentARScreen(
            fragments: WordFragmentFactory.make(from: viewModel.nayamiList)
        )
    }
}

struct WordFragmentARScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let fragments: [WordFragment]

    @State private var selectedFragment: WordFragment?
    @State private var savedFragmentIDs = Set<String>()

    var body: some View {
        ZStack(alignment: .top) {
            WordFragmentARView(fragments: fragments) { fragment in
                selectedFragment = fragment
            }
            .ignoresSafeArea()

            VStack(spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("言葉のかけら")
                            .font(.title2.bold())
                        Text("見つけた言葉をタップして拾おう")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button("閉じる") {
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)
                .padding(.top, 8)

                if fragments.isEmpty {
                    Text("拾える返信がまだありません")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }

                Spacer()

                Text("床や机を映すと、言葉のかけらが現れます")
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.black.opacity(0.55), in: Capsule())
                    .padding(.bottom, 24)
            }
        }
        .sheet(item: $selectedFragment) { fragment in
            WordFragmentSaveSheet(
                fragment: fragment,
                isSaved: savedFragmentIDs.contains(fragment.id),
                onSave: { save(fragment) },
                onClose: { selectedFragment = nil }
            )
            .presentationDetents([.height(270)])
        }
    }

    private func save(_ fragment: WordFragment) {
        guard !savedFragmentIDs.contains(fragment.id) else { return }

        let memo = Memo(
            title: fragment.text,
            content: fragment.isDemo ? "言葉のかけら（体験用）" : "悩み広場から拾った言葉"
        )
        modelContext.insert(memo)
        try? modelContext.save()
        savedFragmentIDs.insert(fragment.id)
    }
}

private struct WordFragmentSaveSheet: View {
    let fragment: WordFragment
    let isSaved: Bool
    let onSave: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            Capsule()
                .fill(.secondary.opacity(0.35))
                .frame(width: 38, height: 5)

            Text("「\(fragment.text)」")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text(fragment.isDemo ? "この言葉をWordboxに保存しますか？" : "悩み広場から拾ったこの言葉を保存しますか？")
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                Button("あとで") {
                    onClose()
                }
                .buttonStyle(.bordered)

                Button(isSaved ? "保存済み" : "Wordboxに保存") {
                    onSave()
                    onClose()
                }
                .buttonStyle(.borderedProminent)
                .disabled(isSaved)
            }
        }
        .padding(24)
    }
}

private struct WordFragmentARView: UIViewRepresentable {
    let fragments: [WordFragment]
    let onPick: (WordFragment) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(fragments: fragments, onPick: onPick)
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
        context.coordinator.updateFragments(fragments)
    }

    static func dismantleUIView(_ arView: ARView, coordinator: Coordinator) {
        arView.session.pause()
        coordinator.stopRainAnimation()
    }

    final class Coordinator: NSObject, ARSessionDelegate {
        weak var arView: ARView?
        var fragments: [WordFragment]
        private let onPick: (WordFragment) -> Void
        private var placedFragmentIDs = Set<String>()
        private var fragmentEntities: [String: Entity] = [:]
        private var fragmentAnchor: AnchorEntity?
        private var basePositions: [String: SIMD3<Float>] = [:]
        private var fallPhases: [String: Float] = [:]
        private var rainStartTime: TimeInterval?
        private var displayLink: CADisplayLink?

        init(fragments: [WordFragment], onPick: @escaping (WordFragment) -> Void) {
            self.fragments = fragments
            self.onPick = onPick
        }

        func updateFragments(_ fragments: [WordFragment]) {
            self.fragments = fragments

            guard let fragmentAnchor else { return }

            let fragmentIDs = Set(fragments.map(\.id))
            for fragmentID in placedFragmentIDs.subtracting(fragmentIDs) {
                fragmentEntities[fragmentID]?.removeFromParent()
                fragmentEntities[fragmentID] = nil
                basePositions[fragmentID] = nil
                fallPhases[fragmentID] = nil
                placedFragmentIDs.remove(fragmentID)
            }

            for (index, fragment) in fragments.enumerated() where !placedFragmentIDs.contains(fragment.id) {
                addFragment(fragment, index: index, to: fragmentAnchor)
            }
        }

        func startSession() {
            guard let arView, ARWorldTrackingConfiguration.isSupported else { return }

            let configuration = ARWorldTrackingConfiguration()
            configuration.planeDetection = []
            arView.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])

            let displayLink = CADisplayLink(target: self, selector: #selector(updateRain))
            displayLink.add(to: .main, forMode: .common)
            self.displayLink = displayLink
        }

        func session(_ session: ARSession, didUpdate frame: ARFrame) {
            if fragmentAnchor == nil {
                placeFragments(at: frame.camera.transform, startTime: CACurrentMediaTime())
            }
        }

        @objc private func updateRain() {
            guard let rainStartTime else { return }
            let elapsed = Float(CACurrentMediaTime() - rainStartTime)
            let fallDuration: Float = 2.6

            for (fragmentID, entity) in fragmentEntities {
                guard let basePosition = basePositions[fragmentID] else { continue }
                let phase = fallPhases[fragmentID] ?? 0
                let progress = (elapsed + phase).truncatingRemainder(dividingBy: fallDuration) / fallDuration

                var position = basePosition
                position.y -= progress * 1.35
                entity.position = position
            }
        }

        func stopRainAnimation() {
            displayLink?.invalidate()
            displayLink = nil
        }

        @objc func didTap(_ gesture: UITapGestureRecognizer) {
            guard let arView else { return }
            let location = gesture.location(in: arView)
            guard var hitEntity = arView.entity(at: location) else { return }

            while true {
                if let fragmentID = fragmentID(from: hitEntity),
                   let fragment = fragments.first(where: { $0.id == fragmentID }) {
                    fragmentEntities[fragmentID]?.removeFromParent()
                    fragmentEntities[fragmentID] = nil
                    basePositions[fragmentID] = nil
                    fallPhases[fragmentID] = nil
                    onPick(fragment)
                    return
                }

                guard let parent = hitEntity.parent else { return }
                hitEntity = parent
            }
        }

        private func placeFragments(at cameraTransform: simd_float4x4, startTime: TimeInterval) {
            guard let arView else { return }

            let anchor = AnchorEntity(world: cameraTransform)
            arView.scene.addAnchor(anchor)
            fragmentAnchor = anchor
            rainStartTime = startTime

            for (index, fragment) in fragments.enumerated() {
                addFragment(fragment, index: index, to: anchor)
            }
        }

        private func addFragment(_ fragment: WordFragment, index: Int, to anchor: AnchorEntity) {
            guard !placedFragmentIDs.contains(fragment.id) else { return }

            let fragmentEntity = makeFragmentEntity(fragment, index: index)
            anchor.addChild(fragmentEntity)

            placedFragmentIDs.insert(fragment.id)
            fragmentEntities[fragment.id] = fragmentEntity
            basePositions[fragment.id] = fragmentEntity.position
            fallPhases[fragment.id] = Float(index % 3) * 0.12
        }

        private func makeFragmentEntity(_ fragment: WordFragment, index: Int) -> Entity {
            let root = Entity()
            root.name = "fragment-\(fragment.id)"

            let glowColor = UIColor.white
            let light = Entity()
            light.name = "glow-light"
            light.components.set(
                PointLightComponent(
                    cgColor: glowColor.cgColor,
                    intensity: 900,
                    attenuationRadius: 1.4
                )
            )

            root.addChild(light)

            var particleMaterial = UnlitMaterial(applyPostProcessToneMap: false)
            var particleColor = particleMaterial.color
            particleColor.__tint = glowColor.withAlphaComponent(0.92).cgColor
            particleMaterial.color = particleColor
            particleMaterial.blending = .transparent(opacity: 0.92)

            let particle = ModelEntity(
                mesh: .generateSphere(radius: 0.019),
                materials: [particleMaterial]
            )
            particle.name = "light-particle"
            root.addChild(particle)
            root.components.set(
                CollisionComponent(shapes: [.generateSphere(radius: 0.11)])
            )

            root.position = scatteredPosition(for: index)
            return root
        }

        private func scatteredPosition(for index: Int) -> SIMD3<Float> {
            let count = max(fragments.count, 1)
            let angle = (Float(index) / Float(count)) * (.pi * 2)
            let ring = 0.65 + Float(index % 3) * 0.28
            return SIMD3<Float>(
                cos(angle) * ring,
                0.85 + Float(index % 2) * 0.18,
                sin(angle) * ring
            )
        }

        private func fragmentID(from entity: Entity) -> String? {
            let prefix = "fragment-"
            guard entity.name.hasPrefix(prefix) else { return nil }
            return String(entity.name.dropFirst(prefix.count))
        }
    }
}
