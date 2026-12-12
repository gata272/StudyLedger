import SwiftUI

/// 単語カード: 正誤トレーナーと長文マイニングを1つに合わせたアプリ。
/// 保存形式は各単体アプリのまま（問題集は Documents/SeigoTrainerSets、
/// マイニングは mining.json）なので、単体版のバックアップやCSVはそのまま読み込める。
enum LedgerTab: Int {
    case sets = 0
    case mining = 1
}

@main
struct StudyLedgerApp: App {
    @StateObject private var setStore = SetStore()
    @StateObject private var miningStore = MiningStore()
    @State private var tab: Int = LedgerTab.sets.rawValue

    var body: some Scene {
        WindowGroup {
            TabView(selection: $tab) {
                SeigoRootView()
                    .tabItem { Label("問題集", systemImage: "books.vertical") }
                    .tag(LedgerTab.sets.rawValue)
                MiningView()
                    .tabItem { Label("長文", systemImage: "text.book.closed") }
                    .tag(LedgerTab.mining.rawValue)
            }
            .environmentObject(setStore)
            .environmentObject(miningStore)
            .tint(Theme.accent)
        }
    }
}
