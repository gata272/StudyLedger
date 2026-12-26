import SwiftUI

struct QuizView: View {
    @ObservedObject var store: SetStore
    let setID: String
    /// 「やめる」でホームまで戻るためのコールバック。nilなら1画面だけ戻る
    var onQuitToHome: (() -> Void)? = nil

    @State private var session: [Question]
    @State private var index = 0
    @State private var graded = false
    @State private var picked: String? = nil
    @State private var currentCorrect: Bool? = nil
    @State private var results: [Int: Bool] = [:]
    @State private var finished = false
    @State private var starredNumbers: Set<Int>
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 正誤の触覚は判定の瞬間だけ。skip・答え表示だけでは鳴らさない。
    @State private var feedbackTrigger = 0
    @State private var feedbackCorrect = true

    /// 片手モード: オフ / 右側 / 左側。出題の途中でも切り替えられる
    private enum HandMode: String {
        case off, right, left
    }

    @AppStorage("seigoHandMode") private var handModeRaw = HandMode.off.rawValue

    private var handMode: HandMode {
        HandMode(rawValue: handModeRaw) ?? .off
    }

    init(store: SetStore, setID: String, questions: [Question], initialIndex: Int = 0, initialResults: [Int: Bool] = [:], initialGraded: Bool = false, onQuitToHome: (() -> Void)? = nil) {
        _store = ObservedObject(wrappedValue: store)
        self.setID = setID
        self.onQuitToHome = onQuitToHome
        _session = State(initialValue: questions)
        let clampedIndex = min(max(initialIndex, 0), max(questions.count - 1, 0))
        _index = State(initialValue: clampedIndex)
        _results = State(initialValue: initialResults)
        _graded = State(initialValue: initialGraded)
        // 選択式で回答済みの問題に戻る場合は、正誤も復元する（答え表示だけの形式ではnilのまま）
        if initialGraded, questions.indices.contains(clampedIndex),
           let recorded = initialResults[questions[clampedIndex].number] {
            _currentCorrect = State(initialValue: recorded)
        }
        _starredNumbers = State(initialValue: Set(questions.filter { $0.starred }.map { $0.number }))
    }

    private var current: Question? {
        session.indices.contains(index) ? session[index] : nil
    }

    private var setName: String {
        store.sets.first { $0.id == setID }?.name ?? "出題中"
    }

    var body: some View {
        Group {
            if finished {
                resultsView
            } else if let q = current {
                quizView(q)
            } else {
                ContentUnavailableView("問題がありません", systemImage: "questionmark.circle")
            }
        }
        .background(Theme.pageBackground)
        .sensoryFeedback(feedbackCorrect ? .success : .error, trigger: feedbackTrigger)
        .navigationTitle(setName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .navigationBarBackButtonHidden(true)
        .onAppear { persistSession() }
        .onChange(of: index) { _, _ in persistSession() }
        .onChange(of: results) { _, _ in persistSession() }
        .onChange(of: graded) { _, _ in persistSession() }
        .onChange(of: scenePhase) { _, phase in
            // バックグラウンドへ移る直前にも保存する（そのままタスクキルされても再開できるように）
            if phase == .background || phase == .inactive {
                persistSession()
            }
        }
        .onChange(of: finished) { _, newValue in
            if newValue {
                QuizSessionStore.clear()
            }
        }
    }

    /// 「やめる」: 確認なしで進行状況を保存して終了する。破棄したい場合は設定画面の「破棄する」から。
    private func quitAndSave() {
        persistSession()
        // 設定画面へ1画面戻るだけだと、自動再開のonAppearで引き戻されることがある。
        // ホームまで一気に戻って終了を確定させる（続きは保存済みなので再開できる）
        if let onQuitToHome {
            onQuitToHome()
        } else {
            dismiss()
        }
    }

    /// 現在の進行状況を「続き」として保存する（結果画面では保存しない）
    private func persistSession() {
        guard !finished, !session.isEmpty else { return }
        let res = Dictionary(uniqueKeysWithValues: results.map { (String($0.key), $0.value) })
        QuizSessionStore.save(SavedQuizSession(
            setID: setID,
            numbers: session.map { $0.number },
            index: index,
            results: res,
            savedAt: Date(),
            currentGraded: graded
        ))
    }

    // MARK: - 出題画面

    private func quizView(_ q: Question) -> some View {
        let mode = answerMode(for: q)
        return VStack(spacing: 0) {
            HStack(spacing: Theme.spaceS) {
                Text("No.\(q.number)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                ScoreMark(score: currentScore(for: q))
                Spacer()
                handModeMenu
                Text("\(index + 1) / \(session.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, Theme.spaceM)
            .padding(.top, Theme.spaceS)

            ProgressTrack(fraction: Double(results.count) / Double(max(session.count, 1)))
                .padding(.horizontal, Theme.spaceM)
                .padding(.vertical, Theme.spaceS)

            if handMode == .off {
                ScrollView {
                    questionContent(q, mode: mode)
                }
                bottomBar(q, mode: mode)
            } else {
                HStack(spacing: 0) {
                    if handMode == .left {
                        sideColumn(q, mode: mode)
                    }
                    ScrollView {
                        questionContent(q, mode: mode)
                    }
                    if handMode == .right {
                        sideColumn(q, mode: mode)
                    }
                }
            }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    if abs(value.translation.height) < 50 {
                        if value.translation.width > 80 {
                            // 左から右へのスワイプで前の問題に戻る
                            goBack()
                        } else if value.translation.width < -80 {
                            // 右から左へのスワイプで、解説を見ずに次の問題へ進む
                            next()
                        }
                    }
                }
        )
    }

    /// 問題文と（回答後の）答え・解説の表示部分。通常モードと片手モードで共用する。
    /// 答えを見る形式では、カード自体のタップでも答えを開ける（下のボタンまで指を運ばない）。
    private func questionContent(_ q: Question, mode: AnswerMode) -> some View {
        VStack(alignment: .leading, spacing: Theme.spaceS) {
            Text(q.front)
                .font(.system(.title3, design: .serif).weight(.medium))
                .lineSpacing(6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)

            if graded {
                Divider()
                VStack(alignment: .leading, spacing: Theme.spaceS) {
                    if let ok = currentCorrect {
                        Label(ok ? "正解" : "不正解",
                              systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(ok ? Theme.correct : Theme.incorrect)
                            .symbolEffect(.bounce, value: ok)
                        Text(q.back)
                            .font(.title3.weight(.semibold))
                    } else {
                        Text(q.back)
                            .font(.title3.weight(.semibold))
                    }
                    if !q.explanation.isEmpty {
                        Text(q.explanation)
                            .font(.callout)
                            .lineSpacing(2)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(reduceMotion ? .opacity
                            : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        // ボックスで囲わず画面幅いっぱいに置く（囲むと余白と行数が増えスクロールが長くなる）
        .padding(.horizontal, Theme.spaceM)
        .padding(.vertical, Theme.spaceS)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            if case .reveal(_) = mode, !graded {
                withAnimation(reduceMotion ? nil : Theme.spring) { graded = true }
            }
        }
        .animation(reduceMotion ? nil : Theme.spring, value: graded)
        .animation(reduceMotion ? nil : Theme.spring, value: index)
    }

    @ViewBuilder
    private func bottomBar(_ q: Question, mode: AnswerMode) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Spacer()
                starButton(q)
                Button("やめる") { quitAndSave() }
                    .buttonStyle(.bordered)
            }
            switch mode {
            case .choice(let options, let correct):
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 76))], spacing: 10) {
                    ForEach(options, id: \.self) { opt in
                        optionButton(opt, correct: correct, question: q)
                    }
                }
                if graded {
                    Button {
                        next()
                    } label: {
                        Text(index + 1 < session.count ? "次の問題へ" : "結果を見る")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .primaryButton()
                } else {
                    Button {
                        skipAndReveal()
                    } label: {
                        Text("スキップ")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.bordered)
                }
            case .reveal:
                if !graded {
                    Button {
                        withAnimation(reduceMotion ? nil : Theme.spring) { graded = true }
                    } label: {
                        Text("答えと解説を見る")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .primaryButton()
                } else {
                    HStack(spacing: 10) {
                        Button {
                            selfGrade(false, question: q)
                        } label: {
                            Text("不正解")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)
                        .tint(Theme.incorrect)

                        Button {
                            skip()
                        } label: {
                            Text("スキップ")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.bordered)

                        Button {
                            selfGrade(true, question: q)
                        } label: {
                            Text("正解")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.correct)
                    }
                }
            }
        }
        .padding()
        .background(.bar)
    }

    private func optionButton(_ opt: String, correct: String, question: Question) -> some View {
        let isCorrect = opt == correct
        let isPicked = opt == picked
        let fill: Color = graded && isCorrect ? Theme.correct
            : graded && isPicked ? Theme.incorrect : Theme.cardBackground
        let fg: Color = graded && (isCorrect || isPicked) ? .white : .primary
        return Button {
            if !graded {
                pick(opt, correct: correct, question: question)
            }
        } label: {
            HStack(spacing: 6) {
                Text(opt)
                    .font(.title2.weight(.semibold))
                if graded && isCorrect {
                    Image(systemName: "checkmark").font(.headline.weight(.bold))
                } else if graded && isPicked {
                    Image(systemName: "xmark").font(.headline.weight(.bold))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fill, in: RoundedRectangle(cornerRadius: Theme.radiusS, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.radiusS, style: .continuous)
                .strokeBorder(graded && (isCorrect || isPicked) ? Color.clear : Theme.line,
                              lineWidth: 1))
            .foregroundStyle(fg)
            .opacity(graded && !isCorrect && !isPicked ? 0.45 : 1)
        }
        .pressable()
        .disabled(graded)
        .animation(reduceMotion ? nil : Theme.spring, value: graded)
        .accessibilityLabel(graded && isCorrect ? "\(opt)、正解"
                            : graded && isPicked ? "\(opt)、あなたの回答、不正解" : opt)
    }

    /// 片手モードの切り替えメニュー（ヘッダーに常駐し、出題中でも変更できる）
    private var handModeMenu: some View {
        Menu {
            Button {
                handModeRaw = HandMode.off.rawValue
            } label: {
                if handMode == .off {
                    Label("オフ", systemImage: "checkmark")
                } else {
                    Text("オフ")
                }
            }
            Button {
                handModeRaw = HandMode.right.rawValue
            } label: {
                if handMode == .right {
                    Label("右側", systemImage: "checkmark")
                } else {
                    Text("右側")
                }
            }
            Button {
                handModeRaw = HandMode.left.rawValue
            } label: {
                if handMode == .left {
                    Label("左側", systemImage: "checkmark")
                } else {
                    Text("左側")
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "hand.raised.fill")
                Text(handMode == .off ? "片手" : (handMode == .right ? "右側" : "左側"))
            }
            .font(.subheadline)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
    }

    private func starButton(_ q: Question, compact: Bool = false) -> some View {
        Button {
            toggleStar(q)
        } label: {
            Image(systemName: starredNumbers.contains(q.number) ? "star.fill" : "star")
                .font(compact ? .title3 : .title2)
                .foregroundStyle(starredNumbers.contains(q.number) ? Theme.star : .secondary)
                .symbolEffect(.bounce, value: starredNumbers.contains(q.number))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 片手モード時の側面コラム。上から、スターとやめるボタン、その下に回答ボタン。
    /// 答えを見る形式では、正解／スキップ／不正解の順に並べる
    private func sideColumn(_ q: Question, mode: AnswerMode) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                starButton(q, compact: true)
                Button("やめる") { quitAndSave() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            Divider()

            switch mode {
            case .choice(let options, let correct):
                VStack(spacing: 10) {
                    ForEach(options, id: \.self) { opt in
                        optionButton(opt, correct: correct, question: q)
                    }
                }
                if graded {
                    sideNextButton
                } else {
                    Button {
                        skipAndReveal()
                    } label: {
                        Text("スキップ")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.bordered)
                }
            case .reveal:
                if !graded {
                    Button {
                        withAnimation(reduceMotion ? nil : Theme.spring) { graded = true }
                    } label: {
                        Text("答えと解説を見る")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .primaryButton()
                } else {
                    Button {
                        selfGrade(true, question: q)
                    } label: {
                        Text("正解")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.correct)

                    Button {
                        skip()
                    } label: {
                        Text("スキップ")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        selfGrade(false, question: q)
                    } label: {
                        Text("不正解")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.incorrect)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        .frame(width: 116)
        .background(.bar)
    }

    private var sideNextButton: some View {
        Button {
            next()
        } label: {
            Text(index + 1 < session.count ? "次の問題へ" : "結果を見る")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .multilineTextAlignment(.center)
        }
        .primaryButton()
    }

    // MARK: - 判定と進行

    /// その問題の現在の値（成績データから読む。回答すると即座に増減する）
    private func currentScore(for q: Question) -> Int {
        store.sets.first { $0.id == setID }?.stats[q.number]?.score ?? 0
    }

    private func toggleStar(_ q: Question) {
        let now = !starredNumbers.contains(q.number)
        if now {
            starredNumbers.insert(q.number)
        } else {
            starredNumbers.remove(q.number)
        }
        store.setStar(setID: setID, questionNumber: q.number, starred: now)
    }

    private func pick(_ opt: String, correct: String, question: Question) {
        picked = opt
        let ok = opt == correct
        currentCorrect = ok
        feedbackCorrect = ok
        feedbackTrigger += 1
        withAnimation(reduceMotion ? nil : Theme.spring) { graded = true }
        results[question.number] = ok
        store.recordResult(setID: setID, questionNumber: question.number, correct: ok)
    }

    private func selfGrade(_ ok: Bool, question: Question) {
        currentCorrect = ok
        feedbackCorrect = ok
        feedbackTrigger += 1
        results[question.number] = ok
        store.recordResult(setID: setID, questionNumber: question.number, correct: ok)
        next()
    }

    /// 選択式でスキップしたとき: 結果は記録せず、解答と解説だけを表示する
    private func skipAndReveal() {
        graded = true
    }

    /// 結果を記録せずに次へ進む（最後の問題なら結果画面へ）
    private func skip() {
        next()
    }

    /// 前の問題に戻る。戻った問題は、回答済みでも常に問題画面（未回答の表示）で開く。
    /// 以前の回答の記録自体は残り、解き直すと上書きされる。
    private func goBack() {
        guard index > 0 else { return }
        index -= 1
        graded = false
        picked = nil
        currentCorrect = nil
    }

    private func next() {
        if index + 1 < session.count {
            index += 1
            graded = false
            picked = nil
            currentCorrect = nil
        } else {
            finished = true
        }
    }

    // MARK: - 結果画面

    private var resultsView: some View {
        let total = results.count
        let correctCount = results.values.filter { $0 }.count
        let wrong = session.filter { results[$0.number] == false }
        return List {
            Section {
                VStack(spacing: Theme.spaceM) {
                    ZStack {
                        Circle().stroke(Color.primary.opacity(0.08), lineWidth: 8)
                        Circle()
                            .trim(from: 0, to: total > 0 ? Double(correctCount) / Double(total) : 0)
                            .stroke(Theme.correct, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 2) {
                            Text(total > 0 ? "\(Int(Double(correctCount) / Double(total) * 100))%" : "—")
                                .font(.title.weight(.bold).monospacedDigit())
                            Text("\(correctCount) / \(total) 問正解")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: 132, height: 132)
                    .accessibilityElement(children: .combine)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.spaceS)
                .listRowBackground(Color.clear)
            }

            if !wrong.isEmpty {
                Section("間違えた問題（\(wrong.count)問）") {
                    ForEach(wrong) { q in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 4) {
                                Text("No.\(q.number)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if starredNumbers.contains(q.number) {
                                    Image(systemName: "star.fill")
                                        .font(.caption2)
                                        .foregroundStyle(Theme.star)
                                }
                            }
                            Text(q.front)
                                .lineLimit(2)
                            Text("正解：\(q.back)")
                                .font(.callout)
                                .foregroundStyle(Theme.accent)
                        }
                    }
                }
            }

            Section {
                if !wrong.isEmpty {
                    Button {
                        retryWrong(wrong)
                    } label: {
                        Label("間違えた問題だけもう一度", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .primaryButton()
                    .listRowBackground(Color.clear)
                }
                Button("終わる") {
                    if let onQuitToHome {
                        onQuitToHome()
                    } else {
                        dismiss()
                    }
                }
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .ledgerBackground()
    }

    private func retryWrong(_ wrong: [Question]) {
        session = wrong
        index = 0
        results = [:]
        graded = false
        picked = nil
        currentCorrect = nil
        finished = false
        persistSession()
    }
}
