import Foundation
import SwiftUI

// MARK: - レアリティ

enum Rarity: Int, Codable, CaseIterable {
    case common = 0
    case rare
    case superRare
    case ultraRare
    case legend

    var name: String {
        switch self {
        case .common: return "コモン"
        case .rare: return "レア"
        case .superRare: return "スーパーレア"
        case .ultraRare: return "ウルトラレア"
        case .legend: return "レジェンド"
        }
    }

    var shortName: String {
        switch self {
        case .common: return "C"
        case .rare: return "R"
        case .superRare: return "SR"
        case .ultraRare: return "UR"
        case .legend: return "LR"
        }
    }

    var color: Color {
        switch self {
        case .common: return Color(red: 0.62, green: 0.66, blue: 0.72)
        case .rare: return Color(red: 0.20, green: 0.55, blue: 0.98)
        case .superRare: return Color(red: 0.66, green: 0.35, blue: 0.98)
        case .ultraRare: return Color(red: 0.98, green: 0.62, blue: 0.10)
        case .legend: return Color(red: 0.98, green: 0.30, blue: 0.55)
        }
    }

    /// 出現率（%）。合計100
    var weight: Int {
        switch self {
        case .common: return 50
        case .rare: return 30
        case .superRare: return 14
        case .ultraRare: return 5
        case .legend: return 1
        }
    }

    /// ダブったときに還元されるコイン
    var dupRefund: Int {
        switch self {
        case .common: return 5
        case .rare: return 15
        case .superRare: return 40
        case .ultraRare: return 120
        case .legend: return 400
        }
    }
}

// MARK: - ガチャアイテム（バッジ）

/// 高校化学（無機・有機・理論）の物質・イオン・元素を集めたコレクションバッジ。
/// 分野ごとに48種類ずつ、全144種類。絵柄は化学式の文字で描く
/// （単体版のバッジ画像は同梱していない）。ウルトラレア以上は「ゴールドバッジ」。
/// detailには受験で役立つ性質・反応・製法などの解説が入る。
struct GachaItem: Identifiable, Codable, Hashable {
    var id: String
    var name: String    // バッジ名（ゴールドは★付き）
    var field: String   // 無機化学／有機化学／理論化学
    var formula: String // 化学式
    var detail: String  // 詳しい説明（性質・反応・受験ポイント）
    var rarity: Rarity

    var isGold: Bool { rarity == .ultraRare || rarity == .legend }
}

/// バッジの分野（化学の3分野）
enum BadgeFields {
    static let all = ["無機化学", "有機化学", "理論化学"]

    static func symbol(_ field: String) -> String {
        switch field {
        case "無機化学": return "testtube.2"
        case "有機化学": return "hexagon.fill"
        default: return "atom"
        }
    }
}

enum Catalog {
    static let items: [GachaItem] = [
        GachaItem(id: "l001", name: "★硫酸", field: "無機化学", formula: "H₂SO₄", detail: "濃硫酸は脱水作用・酸化作用・不揮発性を持つ。希硫酸は強酸。工業的には接触法で製造される（硫黄→SO₂→SO₃→発煙硫酸→希釈）。", rarity: .legend),
        GachaItem(id: "l002", name: "★硝酸", field: "無機化学", formula: "HNO₃", detail: "強酸かつ強い酸化剤。銅とは希硝酸でNO、濃硝酸でNO₂を発生する。オストワルト法（アンモニアの酸化）で製造。王水は硝酸：塩酸＝1：3。", rarity: .legend),
        GachaItem(id: "l003", name: "★アンモニア", field: "無機化学", formula: "NH₃", detail: "水に溶けて弱塩基性を示す。ハーバー・ボッシュ法（N₂＋3H₂、鉄触媒）で合成。噴水実験で水への溶けやすさを確認できる。肥料の原料。", rarity: .legend),
        GachaItem(id: "u001", name: "★塩酸", field: "無機化学", formula: "HCl", detail: "塩化水素の水溶液で強酸。金属と反応して水素を発生する。アンモニアと出会うと白煙（NH₄Cl）を生じる。", rarity: .ultraRare),
        GachaItem(id: "u002", name: "★水酸化ナトリウム", field: "無機化学", formula: "NaOH", detail: "強塩基。潮解性があり空気中のCO₂も吸収する。塩化ナトリウム水溶液の電気分解（イオン交換膜法）で製造。苛性ソーダとも呼ばれる。", rarity: .ultraRare),
        GachaItem(id: "u003", name: "★過酸化水素", field: "無機化学", formula: "H₂O₂", detail: "弱酸性で、酸化剤としても還元剤としても働く。MnO₂を触媒として分解し酸素を発生。オキシドールは約3％の水溶液。", rarity: .ultraRare),
        GachaItem(id: "u004", name: "★オゾン", field: "無機化学", formula: "O₃", detail: "酸素の同素体。強い酸化力を持ち殺菌・漂白に利用される。ヨウ化カリウムデンプン紙を青変させる。", rarity: .ultraRare),
        GachaItem(id: "u005", name: "★二酸化硫黄", field: "無機化学", formula: "SO₂", detail: "還元性があり漂白作用を示す。酸性雨の原因物質。接触法の中間生成物で、刺激臭のある気体。", rarity: .ultraRare),
        GachaItem(id: "u006", name: "★水酸化カルシウム", field: "無機化学", formula: "Ca(OH)₂", detail: "石灰水の溶質。CO₂を通すと白濁し（CaCO₃）、過剰に通すと再び溶ける。消石灰。弱塩基性。", rarity: .ultraRare),
        GachaItem(id: "s001", name: "炭酸ナトリウム", field: "無機化学", formula: "Na₂CO₃", detail: "水溶液は塩基性。ソルベー法（アンモニアソーダ法）で製造される。ガラスの原料。炭酸水素ナトリウムの熱分解でも得られる。", rarity: .superRare),
        GachaItem(id: "s002", name: "炭酸水素ナトリウム", field: "無機化学", formula: "NaHCO₃", detail: "重曹。加熱するとCO₂を発生する（ふくらし粉）。弱酸の塩で水溶液は弱塩基性。胃薬にも使われる。", rarity: .superRare),
        GachaItem(id: "s003", name: "塩化ナトリウム", field: "無機化学", formula: "NaCl", detail: "食塩。イオン結晶で融点が高い。電気分解でNaOHやCl₂を製造する。ナトリウムの炎色反応は黄色。", rarity: .superRare),
        GachaItem(id: "s004", name: "硫酸銅(II)", field: "無機化学", formula: "CuSO₄", detail: "青色結晶は五水和物CuSO₄・5H₂O。加熱すると白色の無水塩になり、水の検出に使われる。ボルドー液の成分。", rarity: .superRare),
        GachaItem(id: "s005", name: "硝酸銀", field: "無機化学", formula: "AgNO₃", detail: "光で分解しやすいため褐色瓶に保存。塩化物イオンと白色沈殿AgClを生じる。モール法ではクロム酸カリウムを指示薬に使う。", rarity: .superRare),
        GachaItem(id: "s006", name: "塩化鉄(III)", field: "無機化学", formula: "FeCl₃", detail: "水溶液は黄褐色。フェノール類と青紫色を呈する。プリント基板のエッチング液にも利用される。", rarity: .superRare),
        GachaItem(id: "s007", name: "過マンガン酸カリウム", field: "無機化学", formula: "KMnO₄", detail: "赤紫色の強い酸化剤。酸化還元滴定の標準液として使われ、自身が指示薬になる。硫酸酸性ではMn²⁺に還元される。", rarity: .superRare),
        GachaItem(id: "s008", name: "二酸化マンガン", field: "無機化学", formula: "MnO₂", detail: "酸化剤。過酸化水素や塩素酸カリウムの分解では触媒として働く。乾電池の減極剤。濃塩酸から塩素を発生させる。", rarity: .superRare),
        GachaItem(id: "s009", name: "酸化カルシウム", field: "無機化学", formula: "CaO", detail: "生石灰。水と激しく反応してCa(OH)₂になり発熱する。乾燥剤に使われる。石灰石の熱分解で製造。", rarity: .superRare),
        GachaItem(id: "s010", name: "硫化水素", field: "無機化学", formula: "H₂S", detail: "腐卵臭のある有毒気体。還元性があり、金属イオンと硫化物の沈殿を生じる。金属イオンの系統分離で重要。", rarity: .superRare),
        GachaItem(id: "s011", name: "一酸化炭素", field: "無機化学", formula: "CO", detail: "無色無臭で有毒（ヘモグロビンと強く結合する）。還元性があり、製鉄では鉄鉱石の還元に使われる。不完全燃焼で発生。", rarity: .superRare),
        GachaItem(id: "r001", name: "二酸化炭素", field: "無機化学", formula: "CO₂", detail: "ドライアイスは昇華する固体。石灰水を白濁させる。炭酸水は弱酸性。温室効果ガスの代表。", rarity: .rare),
        GachaItem(id: "r002", name: "酸素", field: "無機化学", formula: "O₂", detail: "空気の約21％。助燃性がある。過酸化水素の分解や塩素酸カリウムの加熱で発生する。オゾンは同素体。", rarity: .rare),
        GachaItem(id: "r003", name: "水素", field: "無機化学", formula: "H₂", detail: "最も軽い気体。酸素との混合気体は点火で爆発（爆鳴気）。金属と酸の反応で発生。燃料電池の燃料。", rarity: .rare),
        GachaItem(id: "r004", name: "窒素", field: "無機化学", formula: "N₂", detail: "空気の約78％。反応性に乏しく、液体窒素は冷却剤。アンモニアや硝酸の原料になる。", rarity: .rare),
        GachaItem(id: "r005", name: "塩素", field: "無機化学", formula: "Cl₂", detail: "黄緑色で漂白・殺菌作用がある。さらし粉の製造に使用。MnO₂と濃塩酸、またはさらし粉と塩酸で発生させる。", rarity: .rare),
        GachaItem(id: "r006", name: "酸化鉄(III)", field: "無機化学", formula: "Fe₂O₃", detail: "赤さびの主成分。製鉄の原料である赤鉄鉱の成分。テルミット反応で単体の鉄が得られる。", rarity: .rare),
        GachaItem(id: "r007", name: "酸化アルミニウム", field: "無機化学", formula: "Al₂O₃", detail: "アルミナ。両性酸化物。ボーキサイトから精製され、融解塩電解でアルミニウムを得る。ルビー・サファイアの主成分。", rarity: .rare),
        GachaItem(id: "r008", name: "水酸化鉄(III)", field: "無機化学", formula: "Fe(OH)₃", detail: "赤褐色の沈殿。Fe³⁺に塩基を加えると生成する。このコロイド溶液はチンダル現象を示す。", rarity: .rare),
        GachaItem(id: "r009", name: "硫酸鉄(II)", field: "無機化学", formula: "FeSO₄", detail: "淡緑色の結晶。Fe²⁺は還元性があり空気中で酸化されやすい。二クロム酸カリウム滴定で定量できる。", rarity: .rare),
        GachaItem(id: "r010", name: "塩化カルシウム", field: "無機化学", formula: "CaCl₂", detail: "乾燥剤・融雪剤。水によく溶け潮解性を示す。ただしアンモニアの乾燥には使えない。", rarity: .rare),
        GachaItem(id: "r011", name: "硝酸カリウム", field: "無機化学", formula: "KNO₃", detail: "硝石。黒色火薬の原料。カリウムの炎色反応は紫色で、コバルトガラスを通して観察する。肥料にもなる。", rarity: .rare),
        GachaItem(id: "r012", name: "水酸化バリウム", field: "無機化学", formula: "Ba(OH)₂", detail: "強塩基。硫酸イオンと白色沈殿BaSO₄を生じる。CO₂の定量吸収にも利用される。", rarity: .rare),
        GachaItem(id: "r013", name: "硫酸バリウム", field: "無機化学", formula: "BaSO₄", detail: "水に難溶の白色沈殿で、酸にも溶けにくい。X線造影剤に使われる。SO₄²⁻の検出にはBa²⁺を用いる。", rarity: .rare),
        GachaItem(id: "r014", name: "炭酸カルシウム", field: "無機化学", formula: "CaCO₃", detail: "石灰石・大理石の主成分。塩酸を加えるとCO₂を発生する。セメントの原料。鍾乳洞の成分でもある。", rarity: .rare),
        GachaItem(id: "r015", name: "塩化アンモニウム", field: "無機化学", formula: "NH₄Cl", detail: "加熱すると分解して再び結合する（見かけの昇華）。Ca(OH)₂と加熱してアンモニアを発生させる。乾電池の電解質。", rarity: .rare),
        GachaItem(id: "c001", name: "水", field: "無機化学", formula: "H₂O", detail: "分子結晶だが水素結合のため沸点が異常に高い。氷は水素結合で隙間の多い構造となり、水に浮く。電気分解では水素：酸素＝2：1で発生。", rarity: .common),
        GachaItem(id: "c002", name: "一酸化窒素", field: "無機化学", formula: "NO", detail: "無色の気体で、空気に触れるとすぐにNO₂（赤褐色）になる。オストワルト法の中間体。銅と希硝酸の反応で発生する。", rarity: .common),
        GachaItem(id: "c003", name: "二酸化窒素", field: "無機化学", formula: "NO₂", detail: "赤褐色で刺激臭がある。水と反応して硝酸を生じる。2NO₂⇌N₂O₄の平衡があり、温度で色の濃さが変わる。", rarity: .common),
        GachaItem(id: "c004", name: "三酸化硫黄", field: "無機化学", formula: "SO₃", detail: "硫酸の酸無水物。水と反応して硫酸になる。接触法ではSO₂をV₂O₅触媒で酸化して製造する。", rarity: .common),
        GachaItem(id: "c005", name: "五酸化二リン", field: "無機化学", formula: "P₂O₅", detail: "実際はP₄O₁₀。強力な乾燥剤・脱水剤として使われる。リン酸の酸無水物。黄リンの燃焼で生成する。", rarity: .common),
        GachaItem(id: "c006", name: "酸化銅(II)", field: "無機化学", formula: "CuO", detail: "黒色粉末。炭素で還元すると赤色の銅になる。塩酸に溶けて青色の溶液になる。", rarity: .common),
        GachaItem(id: "c007", name: "酸化亜鉛", field: "無機化学", formula: "ZnO", detail: "両性酸化物で白色顔料。酸にも強塩基にも溶ける。亜鉛製錬の中間生成物。", rarity: .common),
        GachaItem(id: "c008", name: "塩化銀", field: "無機化学", formula: "AgCl", detail: "白色沈殿。光で黒変する（写真の原理）。アンモニア水に溶けて錯イオン[Ag(NH₃)₂]⁺を形成する。", rarity: .common),
        GachaItem(id: "c009", name: "臭化銀", field: "無機化学", formula: "AgBr", detail: "淡黄色の沈殿。感光性が強く写真フィルムに利用される。チオ硫酸ナトリウム（ハイポ）で溶ける（定着）。", rarity: .common),
        GachaItem(id: "c010", name: "硫化鉄(II)", field: "無機化学", formula: "FeS", detail: "黒色の固体。希硫酸と反応して硫化水素を発生する（キップの装置）。硫化物沈殿の一つ。", rarity: .common),
        GachaItem(id: "c011", name: "二酸化ケイ素", field: "無機化学", formula: "SiO₂", detail: "石英・水晶の成分。共有結合結晶で硬い。フッ化水素にのみ溶ける。ガラス・セメントの原料。", rarity: .common),
        GachaItem(id: "c012", name: "フッ化水素", field: "無機化学", formula: "HF", detail: "弱酸だがガラス（SiO₂）を溶かすためポリエチレン容器に保存する。蛍石と濃硫酸から発生させる。分子は水素結合で会合する。", rarity: .common),
        GachaItem(id: "c013", name: "次亜塩素酸ナトリウム", field: "無機化学", formula: "NaClO", detail: "漂白剤・消毒液の成分で酸化作用を示す。塩素をNaOHに吸収させて製造。酸と混ぜると塩素が発生して危険。", rarity: .common),
        GachaItem(id: "l004", name: "★ベンゼン", field: "有機化学", formula: "C₆H₆", detail: "芳香族化合物の基本。ベンゼン環は付加反応より置換反応を起こしやすい。平面正六角形の構造で、コールタールから得られる。", rarity: .legend),
        GachaItem(id: "l005", name: "★ニトロベンゼン", field: "有機化学", formula: "C₆H₅NO₂", detail: "ベンゼンを濃硝酸と濃硫酸の混合物でニトロ化して得る。淡黄色の油状液体。還元するとアニリンになる。", rarity: .legend),
        GachaItem(id: "l006", name: "★アセチルサリチル酸", field: "有機化学", formula: "C₉H₈O₄", detail: "アスピリン。サリチル酸を無水酢酸でアセチル化して合成する解熱鎮痛剤。FeCl₃水溶液による呈色で未反応のサリチル酸を検出できる。", rarity: .legend),
        GachaItem(id: "u007", name: "★アニリン", field: "有機化学", formula: "C₆H₅NH₂", detail: "弱塩基性の芳香族アミン。さらし粉水溶液で赤紫色、二クロム酸カリウムで黒色（アニリンブラック）を呈する。ニトロベンゼンの還元で合成。染料の原料。", rarity: .ultraRare),
        GachaItem(id: "u008", name: "★フェノール", field: "有機化学", formula: "C₆H₅OH", detail: "弱酸性（炭酸より弱い酸）。FeCl₃水溶液で青紫色を呈する。工業的にはクメン法で製造され、アセトンも副生する。石炭酸とも呼ばれる。", rarity: .ultraRare),
        GachaItem(id: "u009", name: "★サリチル酸", field: "有機化学", formula: "C₇H₆O₃", detail: "フェノール性ヒドロキシ基とカルボキシ基を併せ持つ。FeCl₃で赤紫色。アスピリンとサリチル酸メチルの原料。コルベ・シュミット法で合成される。", rarity: .ultraRare),
        GachaItem(id: "u010", name: "★テレフタル酸", field: "有機化学", formula: "C₈H₆O₄", detail: "p-キシレンの酸化で製造される。エチレングリコールとの重縮合でPET（ポリエステル）が得られる。パラ位にカルボキシ基を2つ持つ。", rarity: .ultraRare),
        GachaItem(id: "u011", name: "★無水酢酸", field: "有機化学", formula: "(CH₃CO)₂O", detail: "酢酸の酸無水物。アセチル化剤として、アスピリンの合成やセルロースのアセチル化に使われる。水と反応して酢酸になる。", rarity: .ultraRare),
        GachaItem(id: "s012", name: "トルエン", field: "有機化学", formula: "C₆H₅CH₃", detail: "ベンゼンのメチル置換体。側鎖は酸化されやすく、酸化すると安息香酸になる。ニトロ化するとTNT（トリニトロトルエン）が得られる。", rarity: .superRare),
        GachaItem(id: "s013", name: "キシレン", field: "有機化学", formula: "C₈H₁₀", detail: "ベンゼンにメチル基が2つ付いたもので、o-, m-, p-の3種の異性体がある。p-キシレンはテレフタル酸の原料。", rarity: .superRare),
        GachaItem(id: "s014", name: "スチレン", field: "有機化学", formula: "C₈H₈", detail: "付加重合によりポリスチレンが得られる。C=C結合を持つため臭素水を脱色する。エチルベンゼンの脱水素で製造される。", rarity: .superRare),
        GachaItem(id: "s015", name: "ナフタレン", field: "有機化学", formula: "C₁₀H₈", detail: "ベンゼン環が2つ縮合した構造。昇華性があり防虫剤に使われた。酸化すると無水フタル酸が得られる。コールタールに含まれる。", rarity: .superRare),
        GachaItem(id: "s016", name: "酢酸エチル", field: "有機化学", formula: "CH₃COOC₂H₅", detail: "果実のような香りのエステル。酢酸とエタノールのエステル化（濃硫酸触媒）で得られる。酸・塩基で加水分解され、塩基による加水分解はケン化と呼ばれる。", rarity: .superRare),
        GachaItem(id: "s017", name: "アセトン", field: "有機化学", formula: "CH₃COCH₃", detail: "最も簡単なケトン。ヨードホルム反応に陽性。クメン法ではフェノールとともに製造される。水と任意の割合で混ざる。", rarity: .superRare),
        GachaItem(id: "s018", name: "サリチル酸メチル", field: "有機化学", formula: "C₈H₈O₃", detail: "湿布薬の成分。サリチル酸とメタノールのエステル化で得られる。FeCl₃水溶液で赤紫色を呈する。特有のにおいがある。", rarity: .superRare),
        GachaItem(id: "s019", name: "安息香酸", field: "有機化学", formula: "C₆H₅COOH", detail: "芳香族カルボン酸。トルエンの酸化で製造される。食品の防腐剤に使われる。水に溶けにくいが、NaOH水溶液には塩となって溶ける。", rarity: .superRare),
        GachaItem(id: "s020", name: "グルコース", field: "有機化学", formula: "C₆H₁₂O₆", detail: "単糖類。アルデヒド基を持つため還元性を示し、銀鏡反応やフェーリング反応に陽性。α型とβ型がある。デンプンの加水分解で得られる。", rarity: .superRare),
        GachaItem(id: "s021", name: "スクロース", field: "有機化学", formula: "C₁₂H₂₂O₁₁", detail: "ショ糖。グルコースとフルクトースからなる二糖類。自身は非還元性だが、加水分解（転化）すると還元性を示すようになる。", rarity: .superRare),
        GachaItem(id: "s022", name: "エチレングリコール", field: "有機化学", formula: "C₂H₆O₂", detail: "二価アルコール。不凍液の主成分で、PET樹脂の原料。甘味があるが有毒。エチレンを酸化して製造される。", rarity: .superRare),
        GachaItem(id: "r016", name: "メタン", field: "有機化学", formula: "CH₄", detail: "最も簡単なアルカン。天然ガスの主成分。酢酸ナトリウムとソーダ石灰の加熱で発生させる。光のもとで塩素と置換反応を起こす。", rarity: .rare),
        GachaItem(id: "r017", name: "エタン", field: "有機化学", formula: "C₂H₆", detail: "アルカンの一種。完全燃焼でCO₂とH₂Oを生じる。エチレンへの水素付加でも得られる。天然ガスに含まれる。", rarity: .rare),
        GachaItem(id: "r018", name: "プロパン", field: "有機化学", formula: "C₃H₈", detail: "LPガスの主成分。アルカンは反応性に乏しく、主に置換反応と燃焼が問われる。燃焼の量的関係で頻出。", rarity: .rare),
        GachaItem(id: "r019", name: "エチレン", field: "有機化学", formula: "C₂H₄", detail: "アルケン。付加反応を起こし、臭素水を脱色する（マルコフニコフ則）。付加重合でポリエチレンになる。植物の成長ホルモンでもある。エタノールの脱水で発生。", rarity: .rare),
        GachaItem(id: "r020", name: "アセチレン", field: "有機化学", formula: "C₂H₂", detail: "アルキン。炭化カルシウム（カーバイド）に水を加えて発生させる。付加反応で塩化ビニルなどが得られる。アンモニア性硝酸銀溶液と白色沈殿（銀アセチリド）を生じる。", rarity: .rare),
        GachaItem(id: "r021", name: "メタノール", field: "有機化学", formula: "CH₃OH", detail: "一価アルコール。有毒で失明の原因になる。COと2H₂から触媒を用いて合成される。酸化されるとホルムアルデヒド、さらにギ酸になる。", rarity: .rare),
        GachaItem(id: "r022", name: "エタノール", field: "有機化学", formula: "C₂H₅OH", detail: "グルコースのアルコール発酵で生成する。酸化されるとアセトアルデヒド、さらに酢酸になる。濃硫酸と160〜170℃でエチレン、130〜140℃でジエチルエーテルを生じる。", rarity: .rare),
        GachaItem(id: "r023", name: "酢酸", field: "有機化学", formula: "CH₃COOH", detail: "代表的な弱酸。純粋なものは冬季に凍結するため氷酢酸と呼ばれる。エタノールの酸化や、メタノールのカルボニル化で製造される。", rarity: .rare),
        GachaItem(id: "r024", name: "ギ酸", field: "有機化学", formula: "HCOOH", detail: "カルボン酸でありながらアルデヒドの性質も持ち、還元性を示す（銀鏡反応に陽性）。アリの毒液に含まれる。濃硫酸で脱水されるとCOを発生する。", rarity: .rare),
        GachaItem(id: "r025", name: "アセトアルデヒド", field: "有機化学", formula: "CH₃CHO", detail: "還元性があり銀鏡反応・フェーリング反応に陽性。ヨードホルム反応にも陽性。エタノールの酸化や、アセチレンへの水付加で生成する。", rarity: .rare),
        GachaItem(id: "r026", name: "ジエチルエーテル", field: "有機化学", formula: "(C₂H₅)₂O", detail: "麻酔作用のあるエーテル。エタノールを濃硫酸と130〜140℃に加熱して得る。引火性が強く、水に溶けにくいので抽出溶媒に使われる。", rarity: .rare),
        GachaItem(id: "r027", name: "クロロホルム", field: "有機化学", formula: "CHCl₃", detail: "メタンの水素を塩素で置換したもの。麻酔性がある。空気中で酸化されて有毒なホスゲンを生じるため、少量のエタノールを加えて保存する。", rarity: .rare),
        GachaItem(id: "r028", name: "シクロヘキサン", field: "有機化学", formula: "C₆H₁₂", detail: "環式アルカン。安定ないす形配座をとる。ベンゼンへの水素付加で得られ、ナイロン原料の出発物質になる。", rarity: .rare),
        GachaItem(id: "r029", name: "ヘキサン", field: "有機化学", formula: "C₆H₁₄", detail: "アルカン。構造異性体は5種類ある。石油の分留で得られ、有機溶媒や抽出に使われる。", rarity: .rare),
        GachaItem(id: "r030", name: "ブタジエン", field: "有機化学", formula: "C₄H₆", detail: "1,3-ブタジエンは共役二重結合を持つ。スチレンとの共重合で合成ゴム（SBR）の原料になる。", rarity: .rare),
        GachaItem(id: "r031", name: "乳酸", field: "有機化学", formula: "C₃H₆O₃", detail: "ヒドロキシ酸。不斉炭素原子を持ち光学異性体が存在する。筋肉中に生じる疲労物質。ポリ乳酸は生分解性プラスチック。", rarity: .rare),
        GachaItem(id: "c014", name: "プロピン", field: "有機化学", formula: "C₃H₄", detail: "アルキンの一種。末端のC≡C-Hはアンモニア性硝酸銀溶液と沈殿を生じる。付加反応は2段階に進む。", rarity: .common),
        GachaItem(id: "c015", name: "ブタン", field: "有機化学", formula: "C₄H₁₀", detail: "構造異性体が2種（直鎖型と枝分かれ型）あるアルカン。ライターやカセットガスの燃料。", rarity: .common),
        GachaItem(id: "c016", name: "ペンタン", field: "有機化学", formula: "C₅H₁₂", detail: "構造異性体が3種あるアルカン。異性体の数を数える問題で頻出する。石油エーテルの主成分。", rarity: .common),
        GachaItem(id: "c017", name: "ホルムアルデヒド", field: "有機化学", formula: "HCHO", detail: "最も簡単なアルデヒドで還元性を持つ。水溶液はホルマリン。フェノール樹脂の原料。メタノールの酸化で生成する。", rarity: .common),
        GachaItem(id: "c018", name: "シュウ酸", field: "有機化学", formula: "(COOH)₂", detail: "ジカルボン酸。還元性があり、温めた硫酸酸性KMnO₄溶液の滴定で定量される。二水和物の結晶が安定。カルシウム塩は難溶性。", rarity: .common),
        GachaItem(id: "c019", name: "フマル酸", field: "有機化学", formula: "C₄H₄O₄", detail: "マレイン酸のトランス型幾何異性体。マレイン酸と違い、加熱しても容易には脱水して無水物にならない。", rarity: .common),
        GachaItem(id: "c020", name: "マレイン酸", field: "有機化学", formula: "C₄H₄O₄", detail: "シス型のブテン二酸。加熱すると脱水して無水マレイン酸になる。幾何異性体（シス-トランス）の代表例。", rarity: .common),
        GachaItem(id: "c021", name: "クエン酸", field: "有機化学", formula: "C₆H₈O₇", detail: "レモンなどに含まれるヒドロキシ酸で、カルボキシ基を3つ持つ。清涼飲料水の酸味料。体内ではクエン酸回路に登場する。", rarity: .common),
        GachaItem(id: "c022", name: "アラニン", field: "有機化学", formula: "C₃H₇NO₂", detail: "α-アミノ酸。不斉炭素原子を持ち光学異性体がある。双性イオンとして存在し等電点を持つ。タンパク質の構成成分。", rarity: .common),
        GachaItem(id: "c023", name: "グリシン", field: "有機化学", formula: "C₂H₅NO₂", detail: "最も簡単なアミノ酸で、不斉炭素原子を持たない唯一のα-アミノ酸。甘味がある。ニンヒドリン反応で青紫色を呈する。", rarity: .common),
        GachaItem(id: "c024", name: "尿素", field: "有機化学", formula: "CO(NH₂)₂", detail: "ウェーラーが無機物から合成した最初の有機化合物として有名。窒素肥料の代表。加熱で縮合したビウレットはビウレット反応を示す。", rarity: .common),
        GachaItem(id: "c025", name: "アセトアニリド", field: "有機化学", formula: "C₈H₉NO", detail: "アニリンを無水酢酸でアセチル化したアミド。アミノ基の保護やアニリンの確認反応として重要。", rarity: .common),
        GachaItem(id: "c026", name: "グリセリン", field: "有機化学", formula: "C₃H₈O₃", detail: "三価アルコール。油脂のケン化で副生する。ニトログリセリンの原料であり、保湿剤としても使われる。", rarity: .common),
        GachaItem(id: "l007", name: "★フラーレン", field: "理論化学", formula: "C₆₀", detail: "サッカーボール型の構造を持つ炭素の同素体（五角形12個と六角形20個）。ダイヤモンド・黒鉛と並ぶ同素体で、応用研究が進む。", rarity: .legend),
        GachaItem(id: "l008", name: "★ダイヤモンド", field: "理論化学", formula: "C", detail: "共有結合の結晶。正四面体型の構造で非常に硬く、電気を通さない。炭素の同素体の一つ。", rarity: .legend),
        GachaItem(id: "u012", name: "★氷", field: "理論化学", formula: "H₂O", detail: "氷は水素結合により隙間の多い構造をとるため、水より密度が小さい。水の沸点が同族の水素化合物より異常に高いのも水素結合のため。", rarity: .ultraRare),
        GachaItem(id: "u013", name: "★ドライアイス", field: "理論化学", formula: "CO₂", detail: "分子結晶であるCO₂の固体。-78.5℃で液体にならずに気体へ変わる（昇華）。分子間力のみで結びついた結晶。", rarity: .ultraRare),
        GachaItem(id: "u014", name: "★塩化セシウム", field: "理論化学", formula: "CsCl", detail: "イオン結晶。Cs⁺の配位数は8（体心立方型に近い構造）。NaCl型（配位数6）との違いと、限界半径比による決まり方が頻出。", rarity: .ultraRare),
        GachaItem(id: "u015", name: "★硫化亜鉛", field: "理論化学", formula: "ZnS", detail: "閃亜鉛鉱型のイオン結晶で、配位数は4。イオン結晶の代表的な構造の一つ。", rarity: .ultraRare),
        GachaItem(id: "u016", name: "★酸化チタン(IV)", field: "理論化学", formula: "TiO₂", detail: "ルチル型のイオン結晶。光触媒として知られ、白色顔料にも使われる。", rarity: .ultraRare),
        GachaItem(id: "s023", name: "ナトリウムイオン", field: "理論化学", formula: "Na⁺", detail: "一価の陽イオン。炎色反応は黄色。ナトリウムはイオン化エネルギーが小さく、水と激しく反応する。", rarity: .superRare),
        GachaItem(id: "s024", name: "カルシウムイオン", field: "理論化学", formula: "Ca²⁺", detail: "二価の陽イオン。炎色反応は橙赤色。炭酸塩や硫酸塩は水に溶けにくい。骨や貝殻の成分。", rarity: .superRare),
        GachaItem(id: "s025", name: "アルミニウムイオン", field: "理論化学", formula: "Al³⁺", detail: "両性元素のイオン。過剰の水酸化ナトリウムに錯イオン[Al(OH)₄]⁻となって溶ける。ミョウバンはKAl(SO₄)₂・12H₂Oの複塩。", rarity: .superRare),
        GachaItem(id: "s026", name: "塩化物イオン", field: "理論化学", formula: "Cl⁻", detail: "Ag⁺と白色沈殿AgClを生じる。濃硫酸を加えると塩化水素が発生する。海水に多く含まれる。", rarity: .superRare),
        GachaItem(id: "s027", name: "硫酸イオン", field: "理論化学", formula: "SO₄²⁻", detail: "Ba²⁺と白色沈殿BaSO₄を生じ、これは酸にも溶けにくい。正四面体型の多原子イオン。", rarity: .superRare),
        GachaItem(id: "s028", name: "硝酸イオン", field: "理論化学", formula: "NO₃⁻", detail: "平面三角形の多原子イオン。ほとんどの塩が水によく溶ける。褐輪反応で検出される。", rarity: .superRare),
        GachaItem(id: "s029", name: "炭酸イオン", field: "理論化学", formula: "CO₃²⁻", detail: "酸を加えるとCO₂を発生する。Ca²⁺と白色沈殿CaCO₃を生じる。平面三角形の構造。", rarity: .superRare),
        GachaItem(id: "s030", name: "アンモニウムイオン", field: "理論化学", formula: "NH₄⁺", detail: "正四面体型のイオン。強塩基と加熱するとアンモニアを発生する。性質がアルカリ金属イオンと似ている。", rarity: .superRare),
        GachaItem(id: "s031", name: "オキソニウムイオン", field: "理論化学", formula: "H₃O⁺", detail: "水溶液中での水素イオンの実体。酸の水溶液に共通するイオンで、pHはpH＝-log₁₀[H⁺]で定義される。", rarity: .superRare),
        GachaItem(id: "s032", name: "水酸化物イオン", field: "理論化学", formula: "OH⁻", detail: "塩基の水溶液に共通するイオン。25℃ではpH＋pOH＝14。中和反応の本質はH⁺＋OH⁻→H₂O。", rarity: .superRare),
        GachaItem(id: "s033", name: "酢酸イオン", field: "理論化学", formula: "CH₃COO⁻", detail: "弱酸である酢酸の共役塩基。加水分解して水溶液は塩基性を示す。酢酸との混合液は緩衝液になる。", rarity: .superRare),
        GachaItem(id: "s034", name: "過マンガン酸イオン", field: "理論化学", formula: "MnO₄⁻", detail: "赤紫色の多原子イオン。酸性条件ではMn²⁺に還元され強い酸化作用を示す。滴定では自身の色が指示薬になる。", rarity: .superRare),
        GachaItem(id: "r032", name: "カリウム", field: "理論化学", formula: "K", detail: "アルカリ金属。炎色反応は紫色。水と激しく反応する。イオン化傾向が大きい。肥料の三要素の一つ。", rarity: .rare),
        GachaItem(id: "r033", name: "カルシウム", field: "理論化学", formula: "Ca", detail: "アルカリ土類金属。炎色反応は橙赤色。化合物には石灰石や石膏がある。イオン化傾向が大きい。", rarity: .rare),
        GachaItem(id: "r034", name: "アルミニウム", field: "理論化学", formula: "Al", detail: "両性金属。濃硝酸では不動態を形成する。テルミット反応に使われる。ボーキサイトの融解塩電解で製造され、多量の電力を消費する。", rarity: .rare),
        GachaItem(id: "r035", name: "亜鉛", field: "理論化学", formula: "Zn", detail: "両性金属。イオン化傾向は水素より大きく、酸とも強塩基とも反応して水素を発生する。トタンは亜鉛めっき鋼板。", rarity: .rare),
        GachaItem(id: "r036", name: "鉄", field: "理論化学", formula: "Fe", detail: "最も広く利用される金属。イオン化傾向は中程度。空気と水でさびる（赤さび）。高炉で銑鉄、転炉で鋼を製造する。", rarity: .rare),
        GachaItem(id: "r037", name: "銅", field: "理論化学", formula: "Cu", detail: "イオン化傾向が水素より小さく、希硫酸には溶けないが、熱濃硫酸や硝酸には溶ける。電線や青銅・黄銅の材料。", rarity: .rare),
        GachaItem(id: "r038", name: "銀", field: "理論化学", formula: "Ag", detail: "金属の中で最大の電気伝導性・熱伝導性を持つ。硫化水素で黒変する（Ag₂S）。硝酸に溶ける。", rarity: .rare),
        GachaItem(id: "r039", name: "金", field: "理論化学", formula: "Au", detail: "イオン化傾向が最小の金属。王水にのみ溶ける。展性・延性が最大で、装飾品や電子部品に使われる。", rarity: .rare),
        GachaItem(id: "r040", name: "白金", field: "理論化学", formula: "Pt", detail: "触媒として多用される金属（自動車の排ガス浄化、燃料電池など）。王水に溶ける。融点が高い。", rarity: .rare),
        GachaItem(id: "r041", name: "水銀", field: "理論化学", formula: "Hg", detail: "常温で液体である唯一の金属。有毒。他の金属とアマルガム（合金）を作る。", rarity: .rare),
        GachaItem(id: "r042", name: "鉛", field: "理論化学", formula: "Pb", detail: "鉛蓄電池の電極に使われる。硫酸鉛は難溶性。放射線の遮蔽材にも使われる。イオン化傾向は水素より大きい。", rarity: .rare),
        GachaItem(id: "r043", name: "スズ", field: "理論化学", formula: "Sn", detail: "ブリキはスズめっき鋼板。はんだはスズと鉛の合金。イオン化傾向は水素より大きい。", rarity: .rare),
        GachaItem(id: "r044", name: "ニッケル", field: "理論化学", formula: "Ni", detail: "ステンレス鋼の成分。めっきにも使われる。イオン化傾向は水素より大きい。水素化反応の触媒にもなる。", rarity: .rare),
        GachaItem(id: "r045", name: "マグネシウム", field: "理論化学", formula: "Mg", detail: "軽い金属。空気中で強く光を放って燃焼する。イオン化傾向が大きい。炎色反応は示さない。", rarity: .rare),
        GachaItem(id: "r046", name: "バリウム", field: "理論化学", formula: "Ba", detail: "アルカリ土類金属。炎色反応は黄緑色。可溶性の塩は有毒。硫酸バリウムはX線造影剤に使われる。", rarity: .rare),
        GachaItem(id: "c027", name: "黄リン", field: "理論化学", formula: "P₄", detail: "リンの同素体。猛毒で、空気中で自然発火するため水中で保存する。マッチの側薬に使われるのは赤リンの方。", rarity: .common),
        GachaItem(id: "c028", name: "赤リン", field: "理論化学", formula: "P", detail: "リンの同素体。毒性が低く安定で、マッチの側薬に使われる。黄リンを加熱すると得られる。", rarity: .common),
        GachaItem(id: "c029", name: "斜方硫黄", field: "理論化学", formula: "S₈", detail: "硫黄の同素体で、環状分子S₈からなる。常温で安定。単斜硫黄・ゴム状硫黄とともに同素体の代表例。", rarity: .common),
        GachaItem(id: "c030", name: "カーボンナノチューブ", field: "理論化学", formula: "C", detail: "炭素の同素体。円筒状の構造で、強度と導電性に優れる。フラーレンと関連する物質。", rarity: .common),
        GachaItem(id: "c031", name: "活性炭", field: "理論化学", formula: "C", detail: "多孔質で表面積が非常に大きく、吸着剤として脱色・脱臭に使われる。無定形炭素の一つ。", rarity: .common),
        GachaItem(id: "c032", name: "笑気ガス", field: "理論化学", formula: "N₂O", detail: "一酸化二窒素。麻酔性があり、温室効果ガスでもある。硝酸アンモニウムの熱分解で生成する。", rarity: .common),
        GachaItem(id: "c033", name: "四酸化二窒素", field: "理論化学", formula: "N₂O₄", detail: "2NO₂⇌N₂O₄の平衡状態にある。低温では無色のN₂O₄が増え、高温では赤褐色のNO₂が増える（ルシャトリエの原理）。", rarity: .common),
        GachaItem(id: "c034", name: "過塩素酸", field: "理論化学", formula: "HClO₄", detail: "塩素のオキソ酸の中で最も強い酸。塩素の酸化数は+7。強い酸化作用も示す。", rarity: .common),
        GachaItem(id: "c035", name: "亜硝酸", field: "理論化学", formula: "HNO₂", detail: "弱酸で不安定。酸化作用と還元作用の両方を示す。アニリンのジアゾ化には亜硝酸ナトリウムが使われる。", rarity: .common),
        GachaItem(id: "c036", name: "リン酸", field: "理論化学", formula: "H₃PO₄", detail: "三価の弱酸で、中和は3段階に進む。肥料（過リン酸石灰）の成分。リン鉱石に硫酸を作用させて製造する。", rarity: .common),
        GachaItem(id: "c037", name: "ホウ酸", field: "理論化学", formula: "H₃BO₃", detail: "非常に弱い酸。目薬や防腐剤に使われる。ホウ砂はNa₂B₄O₇・10H₂Oで、ガラスの原料になる。", rarity: .common),
        GachaItem(id: "c038", name: "ケイ酸", field: "理論化学", formula: "H₂SiO₃", detail: "ケイ酸ナトリウム水溶液に酸を加えると白色ゲル状の沈殿として得られる。乾燥させたものがシリカゲル（乾燥剤）。", rarity: .common),
        GachaItem(id: "c039", name: "クロム酸カリウム", field: "理論化学", formula: "K₂CrO₄", detail: "黄色の結晶。Ag⁺と赤褐色の沈殿Ag₂CrO₄を生じるため、モール法の指示薬に使われる。クロムの酸化数は+6。", rarity: .common),
        GachaItem(id: "c040", name: "二クロム酸カリウム", field: "理論化学", formula: "K₂Cr₂O₇", detail: "橙赤色の結晶。酸性条件でCr³⁺に還元される強い酸化剤。酸化還元滴定やCODの測定に使われる。", rarity: .common),
    ]

    static func item(id: String) -> GachaItem? {
        items.first { $0.id == id }
    }

    static func items(rarity: Rarity) -> [GachaItem] {
        items.filter { $0.rarity == rarity }
    }

    static func items(field: String) -> [GachaItem] {
        items.filter { $0.field == field }
    }

    static var goldItems: [GachaItem] { items.filter { $0.isGold } }
    static var standardItems: [GachaItem] { items.filter { !$0.isGold } }
}
// MARK: - 科目

enum Subjects {
    static let all = ["国語", "数学ⅠA", "数学ⅡB", "数学ⅢC", "英語", "化学", "物理", "社会", "その他"]

    static func color(_ subject: String) -> Color {
        switch subject {
        case "国語": return .pink
        case "数学ⅠA": return .blue
        case "数学ⅡB": return .teal
        case "数学ⅢC": return .indigo
        case "英語": return .orange
        case "化学": return .green
        case "物理": return .cyan
        case "社会": return .brown
        default: return .gray
        }
    }
}

// MARK: - 勉強記録

struct StudyRecord: Identifiable, Codable {
    var id: UUID
    var date: Date
    var minutes: Int
    var subject: String
    var coinsEarned: Int
}

// MARK: - 保存されるゲーム状態

struct GameState: Codable {
    var coins: Int = 0
    var totalMinutes: Int = 0
    var totalPulls: Int = 0
    var records: [StudyRecord] = []
    var collection: [String: Int] = [:]   // カードID -> 所持数
}

// MARK: - 記録時の獲得内訳

struct EarnResult: Identifiable {
    var id = UUID()
    var minutes: Int
    var subject: String
    var base: Int
    var sessionBonus: Int
    var streakDays: Int
    var streakBonus: Int
    var total: Int { base + sessionBonus + streakBonus }
}

// MARK: - ガチャ結果

struct PullResult: Identifiable {
    var id = UUID()
    var item: GachaItem
    var isNew: Bool
    var refund: Int   // ダブり還元コイン（新規のときは0）
}

// MARK: - 表示用フォーマット

enum SFmt {
    static func minutes(_ m: Int) -> String {
        if m >= 60 {
            let h = m / 60, rest = m % 60
            return rest > 0 ? "\(h)時間\(rest)分" : "\(h)時間"
        }
        return "\(m)分"
    }

    static func clock(seconds: Int) -> String {
        let h = seconds / 3600, m = (seconds % 3600) / 60, s = seconds % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    static func dateShort(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.month, .day], from: d)
        return "\(c.month ?? 0)/\(c.day ?? 0)"
    }

    static let weekdayNames = ["日", "月", "火", "水", "木", "金", "土"]
}
