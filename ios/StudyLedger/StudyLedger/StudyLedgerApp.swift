import SwiftUI

/// 勉強手帳: 正誤トレーナー・長文マイニング・スタディガチャを1つに合わせたアプリ。
/// 保存形式は各単体アプリのまま（問題集は Documents/SeigoTrainerSets、
/// ガチャは studygacha-state.json、マイニングは mining.json）なので、
/// 単体版のバックアップやCSVはそのまま読み込める。
enum LedgerTab: Int {
    case today = 0
    case sets = 1
    case mining = 2
    case record = 3
    case gacha = 4
}

/// タブ切り替えと「今日」から問題集を直接開くためのルーター
final class LedgerRouter: ObservableObject {
    @Published var tab: Int = LedgerTab.today.rawValue
    /// 「今日」で選んだ問題集。問題集タブが開いたら消費される
    @Published var pendingSetID: String? = nil

    func openSet(_ id: String) {
        pendingSetID = id
        tab = LedgerTab.sets.rawValue
    }
}

@main
struct StudyLedgerApp: App {
    @StateObject private var setStore = SetStore()
    @StateObject private var miningStore = MiningStore()
    @StateObject private var gameStore = GameStore()
    @StateObject private var router = LedgerRouter()

    var body: some Scene {
        WindowGroup {
            TabView(selection: $router.tab) {
                TodayView()
                    .tabItem { Label("今日", systemImage: "sun.max") }
                    .tag(LedgerTab.today.rawValue)
                SeigoRootView()
                    .tabItem { Label("問題集", systemImage: "books.vertical") }
                    .tag(LedgerTab.sets.rawValue)
                MiningView()
                    .tabItem { Label("長文", systemImage: "text.book.closed") }
                    .tag(LedgerTab.mining.rawValue)
                RecordView()
                    .tabItem { Label("記録", systemImage: "timer") }
                    .tag(LedgerTab.record.rawValue)
                GachaRootView()
                    .tabItem { Label("ガチャ", systemImage: "gift") }
                    .tag(LedgerTab.gacha.rawValue)
            }
            .environmentObject(setStore)
            .environmentObject(miningStore)
            .environmentObject(gameStore)
            .environmentObject(router)
            .tint(Theme.accent)
        }
    }
}

/// ガチャとバッジ図鑑を1タブに収める。普段使うガチャを先に出す。
struct GachaRootView: View {
    @State private var segment = 0

    var body: some View {
        VStack(spacing: 0) {
            Picker("表示", selection: $segment) {
                Text("ガチャ").tag(0)
                Text("バッジ図鑑").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, Theme.spaceM)
            .padding(.vertical, Theme.spaceS)
            .background(Theme.pageBackground)

            if segment == 0 {
                GachaView()
            } else {
                CollectionView()
            }
        }
    }
}
