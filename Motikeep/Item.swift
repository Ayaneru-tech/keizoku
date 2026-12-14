import Foundation
import SwiftData
import SwiftUI

// ✅ 種別（Todo / Plan）
enum ItemTag: String, Codable {
    case todo
    case plan
}

enum ItemCategory: String, Codable, CaseIterable, Identifiable {
    case uncategorized
    case work
    case study
    case privateLife
    case health
    case shopping
    case finance
    case household
    case family
    case travel
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .uncategorized: "未分類"
        case .work: "仕事"
        case .study: "勉強"
        case .privateLife: "プライベート"
        case .health: "健康"
        case .shopping: "買い物"
        case .finance: "お金"
        case .household: "家事"
        case .family: "家族"
        case .travel: "旅行"
        case .other: "その他"
        }
    }

    var color: Color {
        switch self {
        case .uncategorized: .gray
        case .work: .indigo
        case .study: .blue
        case .privateLife: .purple
        case .health: .green
        case .shopping: .pink
        case .finance: .orange
        case .household: .brown
        case .family: .mint
        case .travel: .cyan
        case .other: .teal
        }
    }
}
extension ItemCategory {
    private static let keywordRules: [(category: ItemCategory, keywords: [String])] = [
    (.work, [
        "会議", "資料", "仕事", "メール", "上司", "取引先",
        "業務", "出勤", "退勤", "残業", "出張", "営業",
        "商談", "打ち合わせ", "打合せ", "ミーティング",
        "プレゼン", "企画", "提案", "報告", "連絡", "相談",
        "報告書", "議事録", "見積書", "契約書", "稟議",
        "決裁", "承認", "提出", "納品", "締切", "納期",
        "会社", "職場", "オフィス", "同僚", "部下", "顧客",
        "クライアント", "プロジェクト", "案件", "勤務",
        "シフト", "勤怠", "タイムカード", "有給", "休暇",
        "面談", "面接", "採用", "転職", "求人", "人事",
        "研修", "業務改善", "在宅勤務", "リモートワーク",
        "テレワーク", "資料作成", "データ入力", "集計",
        "分析", "印刷", "コピー", "FAX", "電話対応",
        "返信", "送信", "確認", "レビュー", "修正",
        "Slack", "Teams", "Zoom", "Excel", "Word",
        "PowerPoint", "スプレッドシート", "Notion",
        "開発", "実装", "設計", "デバッグ", "バグ修正",
        "リリース", "デプロイ", "コードレビュー", "GitHub",
        "プログラミング", "サーバー", "システム", "定例",
        "進捗", "タスク管理", "引き継ぎ", "日報", "週報",
        "月報", "発注", "受注", "検収", "経費精算"
    ]),

    (.study, [
        "勉強", "課題", "試験", "読書", "学校", "講義",
        "学習", "宿題", "予習", "復習", "授業", "自習",
        "受験", "入試", "テスト", "模試", "小テスト",
        "資格", "検定", "問題集", "参考書", "教科書",
        "教材", "ノート", "暗記", "単語", "英単語",
        "英語", "数学", "国語", "理科", "社会", "歴史",
        "地理", "物理", "化学", "生物", "古文", "漢文",
        "英文法", "英会話", "リスニング", "スピーキング",
        "リーディング", "ライティング", "作文", "論文",
        "レポート", "研究", "ゼミ", "卒論", "修論",
        "大学", "大学院", "高校", "中学", "小学校",
        "専門学校", "塾", "予備校", "図書館", "自習室",
        "オンライン講座", "通信教育", "講習", "受講",
        "セミナー", "講演", "講座", "教育", "履修",
        "単位", "成績", "採点", "演習", "過去問",
        "問題演習", "解説", "音読", "筆記", "習字",
        "TOEIC", "TOEFL", "IELTS", "英検", "漢検",
        "簿記", "基本情報", "応用情報", "資格取得",
        "学習計画", "自主学習", "調べ学習", "自由研究",
        "辞書", "翻訳", "語学", "学習記録", "スキルアップ",
        "習い事", "受験勉強", "試験対策", "論文執筆"
    ]),

    (.health, [
        "病院", "運動", "薬", "健康診断", "筋トレ",
        "健康", "通院", "診察", "受診", "診療", "治療",
        "検査", "採血", "血液検査", "尿検査", "内科",
        "外科", "歯医者", "歯科", "眼科", "皮膚科",
        "耳鼻科", "整形外科", "小児科", "婦人科",
        "薬局", "処方箋", "服薬", "投薬", "薬を飲む",
        "サプリ", "サプリメント", "ビタミン", "予防接種",
        "ワクチン", "人間ドック", "検診", "健診",
        "体温", "血圧", "体重", "体脂肪", "心拍数",
        "血糖値", "体調", "発熱", "頭痛", "腹痛",
        "風邪", "花粉症", "アレルギー", "疲労", "腰痛",
        "肩こり", "歯痛", "睡眠", "昼寝", "早寝",
        "早起き", "休息", "休養", "ストレッチ",
        "ランニング", "ジョギング", "ウォーキング",
        "散歩", "ジム", "トレーニング", "ヨガ",
        "ピラティス", "水泳", "有酸素運動", "体操",
        "スクワット", "腹筋", "腕立て", "懸垂",
        "ダイエット", "減量", "増量", "カロリー",
        "栄養", "食事管理", "水分補給", "プロテイン",
        "瞑想", "マインドフルネス", "メンタルヘルス",
        "カウンセリング", "整体", "接骨院", "整骨院",
        "リハビリ", "マッサージ", "歯磨き", "禁煙",
        "禁酒", "目薬", "コンタクト", "健康管理",
        "歩数", "フィットネス", "セルフケア"
    ]),

    (.shopping, [
        "買う", "購入", "スーパー", "買い物", "注文",
        "買い出し", "買って", "買い替え", "買い足し",
        "補充", "ショッピング", "通販", "ネット通販",
        "ネットショップ", "オンラインショップ",
        "Amazon", "楽天", "Yahooショッピング",
        "メルカリ", "ラクマ", "ZOZOTOWN", "ヨドバシ",
        "コンビニ", "ドラッグストア", "薬局",
        "百貨店", "デパート", "ショッピングモール",
        "ホームセンター", "家電量販店", "100均",
        "ダイソー", "セリア", "無印良品", "ニトリ",
        "ユニクロ", "GU", "イオン", "コストコ",
        "食料品", "食品", "食材", "野菜", "果物",
        "肉", "魚", "卵", "牛乳", "パン", "米",
        "飲み物", "お菓子", "調味料", "冷凍食品",
        "日用品", "消耗品", "洗剤", "ティッシュ",
        "トイレットペーパー", "シャンプー", "石鹸",
        "歯ブラシ", "歯磨き粉", "化粧品", "コスメ",
        "スキンケア", "洋服", "衣類", "服", "靴",
        "バッグ", "財布", "アクセサリー", "時計",
        "家具", "家電", "スマホ", "パソコン", "充電器",
        "イヤホン", "文房具", "雑貨", "本", "書籍",
        "プレゼント", "ギフト", "贈り物", "お土産",
        "セール", "割引", "クーポン", "特売", "値引き",
        "ポイント", "価格比較", "在庫", "入荷",
        "取り寄せ", "カート", "レジ", "配送", "配達",
        "宅配", "荷物", "受け取り", "返品", "交換",
        "キャンセル", "再注文", "定期購入", "予約購入"
    ]),

    (.finance, [
        "銀行", "振込", "支払い", "家計簿", "請求書",
        "お金", "現金", "預金", "貯金", "貯蓄",
        "口座", "銀行口座", "口座開設", "口座振替",
        "入金", "出金", "送金", "引き落とし",
        "引き出し", "ATM", "残高", "残高確認",
        "通帳", "記帳", "両替", "決済", "精算",
        "会計", "経理", "帳簿", "記帳", "仕訳",
        "収入", "支出", "出費", "固定費", "変動費",
        "生活費", "食費", "交通費", "通信費", "交際費",
        "医療費", "教育費", "家賃", "水道代",
        "電気代", "ガス代", "光熱費", "携帯料金",
        "公共料金", "月額料金", "年会費", "更新料",
        "クレジットカード", "クレカ", "デビットカード",
        "カード利用", "利用明細", "明細", "領収書",
        "レシート", "請求", "請求額", "未払い", "返金",
        "立替", "立て替え", "割り勘", "集金",
        "給与", "給料", "給料日", "賞与", "ボーナス",
        "税金", "納税", "所得税", "住民税", "消費税",
        "固定資産税", "自動車税", "確定申告",
        "年末調整", "源泉徴収", "控除", "還付金",
        "ふるさと納税", "年金", "国民年金", "保険",
        "生命保険", "健康保険", "保険料", "社会保険",
        "投資", "資産運用", "株式", "株", "証券",
        "投資信託", "積立", "NISA", "iDeCo", "ETF",
        "配当金", "利息", "金利", "債券", "外貨",
        "為替", "FX", "仮想通貨", "暗号資産",
        "住宅ローン", "ローン", "返済", "借入",
        "予算", "節約", "資産", "資産管理", "資金管理",
        "サブスク", "サブスクリプション", "マネーフォワード",
        "PayPay", "楽天ペイ", "電子マネー", "チャージ"
    ]),

    (.household, [
        "掃除", "洗濯", "料理", "ゴミ出し", "洗い物",
        "家事", "片付け", "片づけ", "整理", "整頓",
        "整理整頓", "収納", "断捨離", "大掃除",
        "掃除機", "床掃除", "拭き掃除", "窓拭き",
        "雑巾がけ", "水拭き", "玄関掃除", "トイレ掃除",
        "風呂掃除", "浴室掃除", "キッチン掃除",
        "洗面所", "排水口", "換気扇", "網戸", "窓",
        "カビ取り", "除菌", "消毒", "換気", "除湿",
        "洗濯物", "洗濯機", "乾燥機", "物干し",
        "洗濯物を干す", "洗濯物を畳む", "アイロン",
        "クリーニング", "衣替え", "シーツ交換",
        "布団干し", "寝具", "布団", "ベッドメイク",
        "食器洗い", "皿洗い", "食洗機", "台所",
        "炊飯", "ご飯", "朝食", "昼食", "夕食",
        "朝ごはん", "昼ごはん", "晩ごはん", "夜ごはん",
        "自炊", "献立", "レシピ", "調理", "下ごしらえ",
        "作り置き", "お弁当", "弁当", "離乳食",
        "解凍", "冷凍", "冷蔵庫", "電子レンジ",
        "オーブン", "炊飯器", "調理器具", "鍋",
        "ゴミ", "ごみ", "ごみ出し", "資源ごみ",
        "燃えるゴミ", "燃えないゴミ", "可燃ごみ",
        "不燃ごみ", "粗大ごみ", "粗大ゴミ", "分別",
        "段ボール", "ペットボトル", "空き缶", "古紙",
        "リサイクル", "庭", "庭掃除", "草むしり",
        "草刈り", "水やり", "植木", "観葉植物",
        "ガーデニング", "家庭菜園", "電球交換",
        "電池交換", "フィルター交換", "修理", "修繕",
        "メンテナンス", "DIY", "家具組み立て",
        "模様替え", "引っ越し", "害虫対策", "防虫",
        "ペットの世話", "餌やり", "トイレ交換"
    ]),

    (.family, [
        "家族", "両親", "子ども", "実家", "親",
        "父", "母", "父親", "母親", "お父さん",
        "お母さん", "パパ", "ママ", "父さん", "母さん",
        "祖父", "祖母", "おじいちゃん", "おばあちゃん",
        "兄", "姉", "弟", "妹", "兄弟", "姉妹",
        "夫", "妻", "旦那", "嫁", "配偶者", "夫婦",
        "息子", "娘", "子供", "こども", "赤ちゃん",
        "乳児", "幼児", "孫", "甥", "姪", "いとこ",
        "叔父", "叔母", "伯父", "伯母", "親戚", "親族",
        "義父", "義母", "義両親", "義実家", "身内",
        "育児", "子育て", "保育", "保育園", "幼稚園",
        "学童", "送迎", "お迎え", "送り迎え",
        "保護者", "保護者会", "PTA", "授業参観",
        "三者面談", "家庭訪問", "学校行事", "運動会",
        "入学式", "卒業式", "入園式", "卒園式",
        "発表会", "参観日", "遠足", "お遊戯会",
        "授乳", "ミルク", "おむつ", "オムツ",
        "おむつ替え", "寝かしつけ", "沐浴", "夜泣き",
        "七五三", "お宮参り", "初節句", "お食い初め",
        "誕生日", "記念日", "結婚記念日", "結婚式",
        "結婚", "入籍", "婚約", "出産", "妊娠",
        "母の日", "父の日", "敬老の日", "こどもの日",
        "ひな祭り", "端午の節句", "家族旅行",
        "家族写真", "家族会議", "家族サービス",
        "帰省", "親孝行", "介護", "介助", "見守り",
        "老人ホーム", "デイサービス", "施設訪問",
        "お見舞い", "法事", "法要", "墓参り", "お墓参り",
        "お盆", "親族会", "親戚付き合い"
    ]),

    (.travel, [
        "旅行", "ホテル", "飛行機", "新幹線", "観光",
        "国内旅行", "海外旅行", "一人旅", "ひとり旅",
        "女子旅", "温泉旅行", "日帰り旅行", "小旅行",
        "卒業旅行", "修学旅行", "旅", "旅程", "旅先",
        "宿泊", "宿", "旅館", "民宿", "民泊",
        "ゲストハウス", "ビジネスホテル", "リゾート",
        "温泉", "露天風呂", "温泉宿", "キャンプ",
        "グランピング", "コテージ", "ロッジ",
        "航空券", "チケット", "切符", "乗車券",
        "特急券", "指定席", "自由席", "往復券",
        "フライト", "搭乗券", "搭乗", "空港", "機内",
        "機内持ち込み", "受託手荷物", "手荷物",
        "チェックイン", "チェックアウト", "搭乗手続き",
        "出発", "到着", "乗り換え", "乗換", "経由",
        "直行便", "乗り継ぎ", "トランジット",
        "電車", "列車", "鉄道", "地下鉄", "バス",
        "高速バス", "夜行バス", "タクシー", "レンタカー",
        "カーシェア", "フェリー", "船", "クルーズ",
        "ドライブ", "ツーリング", "高速道路", "駐車場",
        "サービスエリア", "道の駅", "ETC",
        "パスポート", "ビザ", "査証", "入国", "出国",
        "入国審査", "税関", "渡航", "渡航手続き",
        "海外保険", "旅行保険", "外貨両替", "eSIM",
        "Wi-Fiレンタル", "ローミング", "スーツケース",
        "キャリーケース", "トランク", "バックパック",
        "荷造り", "パッキング", "持ち物", "旅行準備",
        "旅行計画", "旅行予約", "宿泊予約", "航空券予約",
        "観光地", "観光名所", "名所", "絶景", "景勝地",
        "世界遺産", "神社", "寺院", "城", "博物館",
        "美術館", "水族館", "動物園", "遊園地",
        "テーマパーク", "レジャー", "観光ツアー",
        "ガイド", "ツアー", "旅行代理店", "旅行会社",
        "じゃらん", "楽天トラベル", "一休",
        "Booking.com", "Airbnb", "Agoda", "Expedia",
        "JTB", "HIS", "ANA", "JAL", "JR"
    ])
    ]

    /// 入力されたタイトルに一致するカテゴリーを返し、一致しない場合は nil を返します。
    static func inferred(from text: String) -> ItemCategory? {
        let normalizedText = text
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalizedText.isEmpty else { return nil }

        for rule in keywordRules {
            if rule.keywords.contains(where: { normalizedText.contains($0.lowercased()) }) {
                return rule.category
            }
        }

        return nil
    }
}


// ✅ SwiftData + Codable 両対応
@Model
final class Item: Codable, Identifiable {

    var id: UUID
    var title: String
    var date: Date
    var isCompleted: Bool
    var completedAt: Date?
    var notificationEnabled: Bool
    var notificationDate: Date?
    var notificationDates: [Date]
    var isAllDay: Bool = false
    var tag: ItemTag
    var category: ItemCategory
    var customCategory: String?

    var categoryTitle: String {
        let trimmedCustomCategory = customCategory?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return category == .other && !trimmedCustomCategory.isEmpty
            ? trimmedCustomCategory
            : category.title
    }

    // ✅ Designated initializer
    init(
        id: UUID = UUID(),
        title: String,
        date: Date,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        notificationEnabled: Bool = false,
        notificationDate: Date? = nil,
        notificationDates: [Date] = [],
        isAllDay: Bool = false,
        tag: ItemTag = .todo,
        category: ItemCategory = .uncategorized,
        customCategory: String? = nil
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.notificationEnabled = notificationEnabled
        self.notificationDate = notificationDate
        self.notificationDates = Array(
            notificationDates.prefix(NotificationTimingOption.maximumCount)
        )
        self.isAllDay = isAllDay
        self.tag = tag
        self.category = category
        self.customCategory = customCategory
    }

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case date
        case isCompleted
        case completedAt
        case notificationEnabled
        case notificationDate
        case notificationDates
        case isAllDay
        case tag
        case category
        case customCategory
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        date = try container.decode(Date.self, forKey: .date)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
        completedAt = try container.decodeIfPresent(Date.self, forKey: .completedAt)
        notificationEnabled = try container.decode(Bool.self, forKey: .notificationEnabled)
        notificationDate = try container.decodeIfPresent(Date.self, forKey: .notificationDate)
        notificationDates = Array(
            (try container.decodeIfPresent([Date].self, forKey: .notificationDates) ?? [])
                .prefix(NotificationTimingOption.maximumCount)
        )
        isAllDay = try container.decodeIfPresent(Bool.self, forKey: .isAllDay) ?? false
        tag = try container.decode(ItemTag.self, forKey: .tag)
        category = try container.decodeIfPresent(ItemCategory.self, forKey: .category) ?? .uncategorized
        customCategory = try container.decodeIfPresent(String.self, forKey: .customCategory)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(date, forKey: .date)
        try container.encode(isCompleted, forKey: .isCompleted)
        try container.encode(completedAt, forKey: .completedAt)
        try container.encode(notificationEnabled, forKey: .notificationEnabled)
        try container.encode(notificationDate, forKey: .notificationDate)
        try container.encode(notificationDates, forKey: .notificationDates)
        try container.encode(isAllDay, forKey: .isAllDay)
        try container.encode(tag, forKey: .tag)
        try container.encode(category, forKey: .category)
        try container.encodeIfPresent(customCategory, forKey: .customCategory)
    }
}
