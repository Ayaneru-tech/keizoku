import SwiftUI
import RealityKit
import ARKit
import QuartzCore

struct WordFragment: Identifiable, Hashable {
    let id: String
    let text: String
    let rarity: WordRarity
}

enum WordRarity: String, CaseIterable, Hashable {
    case common = "ふつう"
    case uncommon = "珍しい"
    case rare = "レア"
    case epic = "超レア"
    case legendary = "伝説"

    var color: Color {
        switch self {
        case .common: return .gray
        case .uncommon: return .mint
        case .rare: return .cyan
        case .epic: return .purple
        case .legendary: return .yellow
        }
    }

    var uiColor: UIColor {
        switch self {
        case .common: return .white
        case .uncommon: return .systemMint
        case .rare: return .systemCyan
        case .epic: return .systemPurple
        case .legendary: return .systemYellow
        }
    }

    var particleRadius: Float {
        switch self {
        case .common: return 0.017
        case .uncommon: return 0.019
        case .rare: return 0.022
        case .epic: return 0.026
        case .legendary: return 0.031
        }
    }

    var lightIntensity: Float {
        switch self {
        case .common: return 700
        case .uncommon: return 900
        case .rare: return 1100
        case .epic: return 1350
        case .legendary: return 1700
        }
    }
}

enum WordFragmentFactory {
    private static let curatedWords = [
        "まずは一歩踏み出そう。",
        "誰かに相談してみよう",
        "やってみなければわからない。",
        "勇気は小さな一歩から。",
        "挑戦することに意味がある。",
        "完璧じゃなくても始めていい。",
        "不安があっても進んでいい。",
        "できることから始めよう。",
        "迷いながらでも前に進める。",
        "自分で限界を決めなくていい。",
        "自分を信じて。",
        "あなたには価値がある。",
        "もっと自信を持っていい。",
        "あなたにはあなたの良さがある。",
        "自分らしくていい。",
        "胸を張っていい。",
        "あなたは唯一無二の存在。",
        "自分の才能を信じよう。",
        "自分を過小評価しなくていい。",
        "あなたには未来を切り開く力がある。",
        "自分の選択を信じていい。",
        "あなたの存在には意味がある。",
        "誰かと比べる必要はない。",
        "自分の長所を大切にしよう。",
        "自分の味方でいよう。",
        "大丈夫。",
        "無理しなくていい。",
        "ゆっくりでいい。",
        "焦らなくていい。",
        "泣いてもいい。",
        "休んでもいい。",
        "そんな日もある。",
        "よく頑張っているね。",
        "今日もお疲れさま。",
        "ここまでよくやってきたね。",
        "一人で抱え込まなくていい。",
        "明日はまた新しい一日。",
        "うまくいかない日があってもいい。",
        "今の気持ちが永遠に続くとは限らない。",
        "立ち止まることも大切。",
        "自分を責めすぎないで。",
        "元気になれない日があってもいい。",
        "今日を乗り越えただけでも十分。",
        "あなたの心を大切にしてね。",
        "失敗は終わりじゃない。",
        "何度でもやり直せる。",
        "転んでもまた立ち上がればいい。",
        "失敗から学べばいい。",
        "失敗してもあなたの価値は変わらない。",
        "一度の失敗で未来は決まらない。",
        "過去よりもこれからが大切。",
        "挑戦した自分を褒めよう。",
        "遠回りから得られるものもある。",
        "間違いを恐れなくていい。",
        "つまずいた場所から始めればいい。",
        "一つの結果があなたのすべてではない。",
        "一歩ずつ進もう。",
        "少しずつでも前進している。",
        "積み重ねが未来をつくる。",
        "小さな成長を喜ぼう。",
        "自分のペースで進もう。",
        "結果を焦らなくていい。",
        "小さな一歩も立派な前進。",
        "続けることで見えてくるものがある。",
        "努力してきた自分を信じよう。",
        "今できることに集中しよう。",
        "一日一日を大切に。",
        "昨日より少し進めばいい。",
        "地道な努力が力になる。",
        "自分の成長を見逃さないで。",
        "休みながら続けてもいい。",
        "大きな変化は小さな積み重ねから生まれる。",
        "今日が新しい始まりになる。",
        "今見えない道もある。",
        "まだ知らない自分に出会える。",
        "人生には新しい選択肢がある。",
        "未来の自分を楽しみにしよう。",
        "今日から新しい物語を始めよう。",
        "そのままのあなたでいい。",
        "自分に優しくしていい。",
        "自分を好きになっていい。",
        "自分の気持ちを大切に。",
        "頑張りすぎなくていい。",
        "すべてを完璧にこなさなくていい。",
        "弱さを見せてもいい。",
        "人に頼ってもいい。",
        "嫌なことには嫌と言っていい。",
        "自分を許してあげよう。",
        "できないことがあってもいい。",
        "誰にでも得意不得意がある。",
        "誰かの期待にすべて応えなくていい。",
        "自分の心に正直でいよう。",
        "何もしない時間も大切。",
        "自分をもっと褒めてあげよう。",
        "頑張れない日も自分を大切に。",
        "ここまで来たことがすごいよ。",
        "幸せの形は人それぞれ。",
        "人と違うことは個性になる。",
        "小さな幸せに気づける心を持とう。",
        "勇気が出るのを待たず、小さく行動してみよう。",
        "弱さを知ることは強さにもなる。",
        "どんな花にもそれぞれの咲く時期がある。",
        "人生の途中で夢が変わってもいい。",
        "自分の歩幅で歩けばいい。",
        "人生は競争ではない。",
        "今日という日は未来への入り口。",
        "希望", "勇気", "自信", "信頼", "安心", "愛情", "感謝", "幸福",
        "前進", "成長", "挑戦", "飛躍", "進化", "躍進", "向上", "発展",
        "可能性", "未来", "夢", "情熱", "信念",
        "決意", "覚悟", "行動", "努力", "継続", "忍耐", "突破", "克服",
        "再起", "再生", "出発", "開花", "才能", "強さ", "優しさ",
        "絆", "友情", "自由", "解放", "充実", "喜び", "笑顔", "輝き",
        "生命力", "活力", "誇り", "個性", "平穏", "安らぎ", "奇跡", "幸運",
        "祝福", "豊かさ", "冒険", "創造", "自立", "自尊", "肯定",
        "受容", "共感", "尊重", "承認", "応援", "励まし", "追い風", "光",
        "夜明け", "明日", "新天地", "道しるべ", "大器晩成", "七転八起", "初志貫徹",
        "一念発起", "日進月歩", "心機一転", "一歩前進", "自己実現"
    ]

    static func make() -> [WordFragment] {
        curatedWords
            .shuffled()
            .prefix(24)
            .map { text in
                WordFragment(
                    id: "curated-\(text)",
                    text: text,
                    rarity: rarity(for: text)
                )
            }
    }

    private static func rarity(for text: String) -> WordRarity {
        let score = text.utf8.reduce(0) { partialResult, byte in
            (partialResult * 31 + Int(byte)) % 100
        }

        switch score {
        case 0..<2: return .legendary
        case 2..<10: return .epic
        case 10..<30: return .rare
        case 30..<60: return .uncommon
        default: return .common
        }
    }
}

struct WordFragmentARSourceView: View {
    var body: some View {
        WordFragmentARScreen(
            fragments: WordFragmentFactory.make()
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
                    Text("勇気づける言葉がまだありません")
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
            content: "言葉のかけら\nレア度: \(fragment.rarity.rawValue)"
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

            Label(fragment.rarity.rawValue, systemImage: "sparkles")
                .font(.headline)
                .foregroundStyle(fragment.rarity.color)

            Text("この言葉をWordboxに保存しますか？")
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
                    respawnFragment(fragmentID)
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

        private func respawnFragment(_ fragmentID: String) {
            guard let anchor = fragmentAnchor,
                  let fragment = fragments.first(where: { $0.id == fragmentID }) else { return }

            fragmentEntities[fragmentID]?.removeFromParent()
            fragmentEntities[fragmentID] = nil
            basePositions[fragmentID] = nil
            fallPhases[fragmentID] = nil
            placedFragmentIDs.remove(fragmentID)

            let index = Int.random(in: 0..<max(fragments.count, 1))
            addFragment(fragment, index: index, to: anchor)
            fallPhases[fragmentID] = Float.random(in: 0..<2.6)
        }

        private func makeFragmentEntity(_ fragment: WordFragment, index: Int) -> Entity {
            let root = Entity()
            root.name = "fragment-\(fragment.id)"

            let glowColor = fragment.rarity.uiColor
            let light = Entity()
            light.name = "glow-light"
            light.components.set(
                PointLightComponent(
                    cgColor: glowColor.cgColor,
                    intensity: fragment.rarity.lightIntensity,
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
                mesh: .generateSphere(radius: fragment.rarity.particleRadius),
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

        private func scatteredPosition(for _: Int) -> SIMD3<Float> {
            let angle = Float.random(in: 0..<(Float.pi * 2))
            let ring = Float.random(in: 0.55...1.45)
            return SIMD3<Float>(
                cos(angle) * ring,
                Float.random(in: 0.65...1.4),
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
