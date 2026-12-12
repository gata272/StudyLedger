import SwiftUI

/// 単語カード: 正誤トレーナーと長文マイニングを1つに合わせたアプリ。
/// 保存形式は各単体アプリのまま（問題集は Documents/SeigoTrainerSets、
/// マイニングは mining.json、勉強記録は study-records.json）なので、
/// 単体版のバックアップやCSVはそのまま読み込める。
enum LedgerTab: Int {
    case today = 0
    case sets = 1
    case mining = 2
    case record = 3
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
    @StateObject private var studyStore = StudyStore()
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
            }
            .environmentObject(setStore)
            .environmentObject(miningStore)
            .environmentObject(studyStore)
            .environmentObject(router)
            .tint(Theme.accent)
        }
    }
}
