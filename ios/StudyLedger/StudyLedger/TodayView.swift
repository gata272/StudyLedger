import SwiftUI
import Charts

/// 「今日」タブ。普段使うもの（勉強タイマーの開始、問題集の選択、
/// 中断したクイズの再開、長文カードの追加）を開いてすぐ触れる場所に置く。
struct TodayView: View {
    @EnvironmentObject private var setStore: SetStore
    @EnvironmentObject private var miningStore: MiningStore
    @EnvironmentObject private var gameStore: GameStore
    @EnvironmentObject private var router: LedgerRouter

    @State private var earn: EarnResult? = nil
    @State private var showAddToSet = false
    @State private var addedNotice: String? = nil
    @State private var savedSession: SavedQuizSession? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.spaceL) {
                    header
                    timerCard
                    if let savedSession, let set = setStore.sets.first(where: { $0.id == savedSession.setID }) {
                        resumeCard(session: savedSession, set: set)
                    }
                    setsSection
                    if !miningStore.cards.isEmpty {
                        miningCard
                    }
                    weekChartCard
                }
                .padding(Theme.spaceM)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.pageBackground)
            .navigationTitle("今日")
            .onAppear {
                savedSession = QuizSessionStore.load()
            }
            .sheet(item: $earn) { result in
                EarnSheet(result: result)
            }
            .sheet(isPresented: $showAddToSet) {
                AddCardsToSetView { notice in
                    addedNotice = notice
                }
            }
            .alert("問題集に追加しました", isPresented: Binding(
                get: { addedNotice != nil },
                set: { if !$0 { addedNotice = nil } }
            )) {
                Button("問題集を開く") {
                    addedNotice = nil
                    router.tab = LedgerTab.sets.rawValue
                }
                Button("閉じる", role: .cancel) { addedNotice = nil }
            } message: {
                Text(addedNotice ?? "")
            }
        }
    }

    // MARK: - 見出し（今日の数字）

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.spaceS) {
            Text(todayLabel)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: Theme.spaceM) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(SFmt.minutes(gameStore.todayMinutes))
                        .font(.largeTitle.weight(.semibold))
                        .monospacedDigit()
                    Text("今日の勉強")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(gameStore.currentStreak)日")
                        .font(.title2.weight(.semibold))
                        .monospacedDigit()
                    Text("連続")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                CoinBadge(amount: gameStore.state.coins)
            }
            HStack(spacing: Theme.spaceS) {
                Text("Lv.\(gameStore.level) \(gameStore.levelTitle)")
                    .font(.subheadline.weight(.semibold))
                Text("次のレベルまであと\(gameStore.minutesToNextLevel)分")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            ProgressView(value: gameStore.levelProgress)
                .tint(Theme.accent)
        }
    }

    private var todayLabel: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日（E）"
        return f.string(from: Date())
    }

    // MARK: - 勉強タイマー（開始が最優先）

    private var timerCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.spaceM) {
                SectionLabel(title: "勉強タイマー",
                             detail: gameStore.timerRunning ? "計測中" : nil)
                subjectChips
                HStack(alignment: .center, spacing: Theme.spaceM) {
                    TimelineView(.periodic(from: Date(), by: 1)) { context in
                        Text(SFmt.clock(seconds: gameStore.timerElapsed(now: context.date)))
                            .font(.system(size: 40, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                    }
                    Spacer()
                    timerButtons
                }
                Text("終わったら記録すると、分数ぶんのコインが入ります。手入力や履歴は記録タブにあります。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var subjectChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.spaceS) {
                ForEach(Subjects.all, id: \.self) { subject in
                    let selected = gameStore.timerSubject == subject
                    Button {
                        gameStore.timerSubject = subject
                    } label: {
                        Text(subject)
                            .font(.subheadline.weight(selected ? .semibold : .regular))
                            .padding(.horizontal, 13)
                            .frame(minHeight: 44)
                            .background(selected ? Theme.accent : Theme.cardBackground,
                                        in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
                            .foregroundStyle(selected ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    @ViewBuilder
    private var timerButtons: some View {
        if gameStore.timerRunning {
            HStack(spacing: Theme.spaceS) {
                Button("一時停止") { gameStore.timerPause() }
                    .buttonStyle(.bordered)
                    .frame(minHeight: 44)
                Button("終わって記録") { finishTimer() }
                    .primaryButton()
                    .frame(minHeight: 44)
            }
        } else if gameStore.timerElapsed(now: Date()) > 0 {
            HStack(spacing: Theme.spaceS) {
                Button("再開") { gameStore.timerStart() }
                    .buttonStyle(.bordered)
                    .frame(minHeight: 44)
                Button("終わって記録") { finishTimer() }
                    .primaryButton()
                    .frame(minHeight: 44)
            }
        } else {
            Button {
                gameStore.timerStart()
            } label: {
                Label("勉強を始める", systemImage: "play.fill")
                    .frame(minHeight: 44)
            }
            .primaryButton()
        }
    }

    private func finishTimer() {
        if let result = gameStore.timerFinish(subject: gameStore.timerSubject) {
            earn = result
        }
    }

    // MARK: - 中断したクイズの再開

    private func resumeCard(session: SavedQuizSession, set: LoadedSet) -> some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.spaceS) {
                SectionLabel(title: "続きから解く")
                Text("「\(set.name)」の\(min(session.index + 1, session.numbers.count))問目で止まっています。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button {
                    router.openSet(set.id)
                } label: {
                    Label("続きを開く", systemImage: "arrow.uturn.forward")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .primaryButton()
            }
        }
    }

    // MARK: - 問題集の選択

    private var setsSection: some View {
        VStack(alignment: .leading, spacing: Theme.spaceS) {
            SectionLabel(title: "問題集",
                         detail: setStore.sets.isEmpty ? nil : "\(setStore.sets.count)件")
            if setStore.sets.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: Theme.spaceS) {
                        Text("まだ問題集がありません。CSVやZIPを読み込むか、長文タブで作ったカードを追加してください。")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button {
                            router.tab = LedgerTab.sets.rawValue
                        } label: {
                            Label("問題集を読み込む", systemImage: "plus")
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .tint(Theme.accent)
                    }
                }
            } else {
                Card {
                    VStack(spacing: 0) {
                        ForEach(Array(setStore.sets.prefix(5).enumerated()), id: \.element.id) { index, set in
                            if index > 0 {
                                Divider()
                            }
                            Button {
                                router.openSet(set.id)
                            } label: {
                                HStack(spacing: Theme.spaceM) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(set.name)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                        HStack(spacing: Theme.spaceM) {
                                            Text("全\(set.questions.count)問")
                                            if set.wrongRemaining > 0 {
                                                Text("間違い残り\(set.wrongRemaining)問")
                                                    .foregroundStyle(Theme.accent)
                                            }
                                            if set.starredCount > 0 {
                                                Text("スター\(set.starredCount)問")
                                            }
                                        }
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if setStore.sets.count > 5 {
                    Button("すべての問題集を見る") {
                        router.tab = LedgerTab.sets.rawValue
                    }
                    .font(.subheadline)
                    .frame(minHeight: 44)
                }
            }
        }
    }

    // MARK: - 長文カード

    private var miningCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.spaceS) {
                SectionLabel(title: "長文のカード",
                             detail: "\(miningStore.cards.count)枚")
                Text("セクション「\(miningStore.section)」のカードが、まだ問題集に入っていません。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack(spacing: Theme.spaceS) {
                    Button {
                        showAddToSet = true
                    } label: {
                        Label("問題集に追加", systemImage: "books.vertical")
                            .frame(minHeight: 44)
                    }
                    .primaryButton()
                    Button("長文を開く") {
                        router.tab = LedgerTab.mining.rawValue
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.accent)
                    .frame(minHeight: 44)
                }
            }
        }
    }

    // MARK: - 最近7日

    private var weekChartCard: some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.spaceS) {
                SectionLabel(title: "最近7日の勉強時間")
                Chart(gameStore.last7Days, id: \.date) { day in
                    BarMark(
                        x: .value("曜日", weekdayLabel(day.date)),
                        y: .value("分", day.minutes)
                    )
                    .foregroundStyle(
                        Calendar.current.isDateInToday(day.date)
                            ? Theme.accent
                            : Color.primary.opacity(0.22))
                    .cornerRadius(4)
                }
                .chartYAxisLabel("分")
                .frame(height: 140)
                Text("朱色は今日です。累計は\(SFmt.minutes(gameStore.state.totalMinutes))、ガチャは\(gameStore.state.totalPulls)回引いています。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }

    private func weekdayLabel(_ d: Date) -> String {
        let wd = Calendar.current.component(.weekday, from: d)
        return SFmt.weekdayNames[wd - 1]
    }
}
