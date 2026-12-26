import SwiftUI
import Translation
import UIKit

// MARK: - 原形化

enum Lemmatizer {
    static let irregular: [String: String] = [
        "am": "be", "is": "be", "are": "be", "was": "be", "were": "be",
        "been": "be", "being": "be", "has": "have", "had": "have",
        "does": "do", "did": "do", "done": "do", "went": "go", "gone": "go",
        "saw": "see", "seen": "see", "took": "take", "taken": "take",
        "gave": "give", "given": "give", "found": "find", "thought": "think",
        "told": "tell", "became": "become", "left": "leave", "felt": "feel",
        "brought": "bring", "began": "begin", "begun": "begin", "kept": "keep",
        "held": "hold", "wrote": "write", "written": "write", "stood": "stand",
        "heard": "hear", "let": "let", "meant": "mean", "set": "set",
        "met": "meet", "ran": "run", "paid": "pay", "sat": "sit",
        "spoke": "speak", "spoken": "speak", "lay": "lie", "led": "lead",
        "read": "read", "grew": "grow", "grown": "grow", "lost": "lose",
        "fell": "fall", "fallen": "fall", "sent": "send", "built": "build",
        "understood": "understand", "drew": "draw", "drawn": "draw",
        "broke": "break", "broken": "break", "spent": "spend", "cut": "cut",
        "rose": "rise", "risen": "rise", "drove": "drive", "driven": "drive",
        "bought": "buy", "wore": "wear", "worn": "wear", "chose": "choose",
        "chosen": "choose", "sought": "seek", "threw": "throw", "thrown": "throw",
        "caught": "catch", "dealt": "deal", "fought": "fight", "taught": "teach",
        "children": "child", "men": "man", "women": "woman", "people": "person",
        "feet": "foot", "teeth": "tooth", "mice": "mouse", "geese": "goose",
        "lives": "life", "wives": "wife", "leaves": "leaf", "wolves": "wolf",
        "better": "good", "best": "good", "worse": "bad", "worst": "bad",
        "more": "much", "most": "much", "less": "little", "least": "little",
        "data": "datum", "phenomena": "phenomenon", "criteria": "criterion",
        "analyses": "analysis", "hypotheses": "hypothesis",
    ]

    /// 規則変化の簡易原形化。完璧ではないので画面で手直しできる前提。
    static func lemma(of rawWord: String) -> String {
        var word = rawWord.lowercased()
        if word.hasSuffix("'s") { word = String(word.dropLast(2)) }
        if let hit = irregular[word] { return hit }
        guard word.count > 3 else { return word }

        if word.hasSuffix("ies") {
            return String(word.dropLast(3)) + "y"          // studies -> study
        }
        if word.hasSuffix("ied") {
            return String(word.dropLast(3)) + "y"          // studied -> study
        }
        if word.hasSuffix("ing") {
            var stem = String(word.dropLast(3))
            if stem.hasSuffix("y") && stem.count > 2 {
                // lying -> lie 型は例外が多いのでそのまま
            }
            stem = undouble(stem)                          // running -> run
            if needsE(stem) { stem += "e" }                // making -> make
            return stem
        }
        if word.hasSuffix("ed") {
            var stem = String(word.dropLast(2))
            stem = undouble(stem)                          // stopped -> stop
            if needsE(stem) { stem += "e" }                // liked -> like
            return stem
        }
        if word.hasSuffix("est") && word.count > 5 {
            return undouble(String(word.dropLast(3)))      // biggest -> big
        }
        if word.hasSuffix("er") && word.count > 5 {
            // bigger -> big。ただし teacher 等の名詞も切れるので長さで緩める
            let stem = String(word.dropLast(2))
            if stem.last == stem.dropLast().last { return undouble(stem) }
            return word
        }
        if word.hasSuffix("es") {
            let stem = String(word.dropLast(2))
            if stem.hasSuffix("s") || stem.hasSuffix("x") || stem.hasSuffix("z")
                || stem.hasSuffix("ch") || stem.hasSuffix("sh") {
                return stem                                // watches -> watch
            }
            return String(word.dropLast(1))                // makes -> make
        }
        if word.hasSuffix("s") && !word.hasSuffix("ss") && !word.hasSuffix("us")
            && !word.hasSuffix("is") {
            return String(word.dropLast(1))                // books -> book
        }
        return word
    }

    private static func undouble(_ stem: String) -> String {
        guard stem.count >= 2 else { return stem }
        let last = stem.last!
        let prev = stem[stem.index(stem.endIndex, offsetBy: -2)]
        if last == prev && !"aeiou".contains(last) {
            return String(stem.dropLast(1))
        }
        return stem
    }

    /// 子音+母音+子音で終わる語幹は e を戻す（mak->make, lik->like）。
    /// ただし open, visit のような多音節は対象外にしたいので母音の数を数える。
    private static func needsE(_ stem: String) -> Bool {
        let vowels = stem.filter { "aeiou".contains($0) }.count
        guard vowels == 1, stem.count >= 3 else { return false }
        let chars = Array(stem)
        let n = chars.count
        return !"aeiou".contains(chars[n - 3])
            && "aeiou".contains(chars[n - 2])
            && !"aeiouwxy".contains(chars[n - 1])
    }
}

// MARK: - モデル

struct MiningCard: Identifiable, Codable, Sendable {
    var id: String = UUID().uuidString
    var lemma: String
    var forms: [String]
    var context: String
    var meaning: String
}

/// 保存済みの長文1件。カード・段落メモ・WPMも一緒に持つ。
struct MiningPassage: Identifiable, Codable {
    var id: String = UUID().uuidString
    var title: String
    var text: String
    var section: String
    var cards: [MiningCard]
    var paragraphMemos: [String] = []
    var wpm: Int? = nil
    var updatedAt: Date = Date()

    var wordCount: Int { MiningView.tokenize(text).count }
}

private struct MiningState: Codable {
    var text: String
    var section: String
    var cards: [MiningCard]
    var passages: [MiningPassage]? = nil
    var currentID: String? = nil
    var paragraphMemos: [String]? = nil
    var wpm: Int? = nil
}

@MainActor
final class MiningStore: ObservableObject {
    @Published var text: String = "" { didSet { scheduleSave() } }
    @Published var section: String = "" { didSet { scheduleSave() } }
    @Published var cards: [MiningCard] = [] { didSet { scheduleSave() } }
    @Published var title: String = "" { didSet { scheduleSave() } }
    @Published var paragraphMemos: [String] = [] { didSet { scheduleSave() } }
    @Published var wpm: Int? = nil { didSet { scheduleSave() } }
    @Published private(set) var passages: [MiningPassage] = []
    @Published private(set) var currentID: String = UUID().uuidString
    @Published var knownWords: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(knownWords).sorted(), forKey: "mining.knownWords") }
    }

    private var saveTask: Task<Void, Never>? = nil
    private var isSwitching = false

    init() {
        if let state = DocStore.load(MiningState.self, from: "mining.json") {
            text = state.text
            section = state.section
            cards = state.cards
            paragraphMemos = state.paragraphMemos ?? []
            wpm = state.wpm
            if let saved = state.passages, !saved.isEmpty {
                passages = saved
                currentID = state.currentID ?? saved[0].id
                if let current = saved.first(where: { $0.id == currentID }) {
                    title = current.title
                }
            } else if !state.text.isEmpty || !state.cards.isEmpty {
                // 旧形式（長文1件）からライブラリへ移行
                let passage = MiningPassage(title: state.section, text: state.text,
                                            section: state.section, cards: state.cards,
                                            paragraphMemos: paragraphMemos, wpm: wpm)
                passages = [passage]
                currentID = passage.id
                title = passage.title
            }
        }
        if section.isEmpty {
            let f = DateFormatter()
            f.locale = Locale(identifier: "ja_JP")
            f.dateFormat = "M月d日の長文"
            section = f.string(from: Date())
        }
        knownWords = Set(UserDefaults.standard.stringArray(forKey: "mining.knownWords") ?? [])
    }

    /// 現在の作業内容をライブラリの該当長文へ反映する。
    private func syncCurrentPassage() {
        guard !isSwitching else { return }
        let passage = MiningPassage(id: currentID,
                                    title: title.isEmpty ? section : title,
                                    text: text, section: section, cards: cards,
                                    paragraphMemos: paragraphMemos, wpm: wpm,
                                    updatedAt: Date())
        if let index = passages.firstIndex(where: { $0.id == currentID }) {
            passages[index] = passage
        } else if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !cards.isEmpty {
            passages.insert(passage, at: 0)
        }
        passages.sort { $0.updatedAt > $1.updatedAt }
    }

    func openPassage(_ passage: MiningPassage) {
        syncCurrentPassage()
        isSwitching = true
        defer { isSwitching = false }
        currentID = passage.id
        title = passage.title
        text = passage.text
        section = passage.section
        cards = passage.cards
        paragraphMemos = passage.paragraphMemos
        wpm = passage.wpm
        isSwitching = false
        scheduleSave()
    }

    func newPassage() {
        syncCurrentPassage()
        isSwitching = true
        defer { isSwitching = false }
        currentID = UUID().uuidString
        title = ""
        text = ""
        cards = []
        paragraphMemos = []
        wpm = nil
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日の長文"
        section = f.string(from: Date())
        isSwitching = false
        scheduleSave()
    }

    func deletePassage(id: String) {
        passages.removeAll { $0.id == id }
        if id == currentID {
            if let next = passages.first {
                openPassage(next)
                return
            }
            newPassage()
            return
        }
        scheduleSave()
    }

    private func scheduleSave() {
        saveTask?.cancel()
        syncCurrentPassage()
        let snapshot = MiningState(text: text, section: section, cards: cards,
                                   passages: passages, currentID: currentID,
                                   paragraphMemos: paragraphMemos, wpm: wpm)
        saveTask = Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            guard !Task.isCancelled else { return }
            DocStore.save(snapshot, to: "mining.json")
        }
    }

    var selectedLemmas: Set<String> { Set(cards.map(\.lemma)) }

    func toggle(word: String, sentence: String) {
        let lemma = Lemmatizer.lemma(of: word)
        if let index = cards.firstIndex(where: { $0.lemma == lemma }) {
            cards.remove(at: index)
        } else {
            cards.append(MiningCard(lemma: lemma, forms: [word.lowercased()],
                                    context: sentence, meaning: ""))
            knownWords.remove(lemma)
        }
    }

    /// 熟語・句動詞は原形をそのまま見出しにする。
    func togglePhrase(lemma: String, form: String, sentence: String) {
        if let index = cards.firstIndex(where: { $0.lemma == lemma }) {
            cards.remove(at: index)
        } else {
            cards.append(MiningCard(lemma: lemma, forms: [form.lowercased()],
                                    context: sentence, meaning: ""))
            knownWords.remove(lemma)
        }
    }

    func toggleKnownPhrase(lemma: String) {
        if knownWords.contains(lemma) {
            knownWords.remove(lemma)
        } else {
            knownWords.insert(lemma)
            cards.removeAll { $0.lemma == lemma }
        }
    }

    /// 頻出未知語などをまとめてカード化する（既存カード・既知語は除く）。
    func addCards(_ entries: [(lemma: String, form: String, sentence: String)]) {
        let existing = selectedLemmas
        var added: [MiningCard] = []
        for entry in entries where !existing.contains(entry.lemma) {
            added.append(MiningCard(lemma: entry.lemma,
                                    forms: [entry.form.lowercased()],
                                    context: entry.sentence, meaning: ""))
            knownWords.remove(entry.lemma)
        }
        if !added.isEmpty { cards.append(contentsOf: added) }
    }

    func toggleKnown(word: String) {
        let lemma = Lemmatizer.lemma(of: word)
        if knownWords.contains(lemma) {
            knownWords.remove(lemma)
        } else {
            knownWords.insert(lemma)
            cards.removeAll { $0.lemma == lemma }
        }
    }

    /// 正誤トレーナー形式CSV: 番号,表面,裏面,解説,セクション
    func makeCSV() -> String {
        var lines = ["番号,表面,裏面,解説,セクション"]
        for (index, card) in cards.enumerated() {
            let explanation = card.context.isEmpty
                ? card.forms.joined(separator: " / ")
                : card.context
            let fields = [String(index + 1), card.lemma, card.meaning, explanation, section]
            lines.append(fields.map(csvField).joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }
}

// MARK: - 単語の流れ表示

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? 320
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize,
                       subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - 画面

struct MiningView: View {
    @EnvironmentObject private var store: MiningStore
    @AppStorage("mining.mode") private var modeRaw: String = Mode.unknown.rawValue
    private var mode: Mode { Mode(rawValue: modeRaw) ?? .unknown }
    @State private var shareItem: MiningShareItem? = nil
    @State private var showAddToSet = false
    @State private var addedNotice: String? = nil
    @AppStorage("mining.emphasizeUnknown") private var emphasizeUnknown = false
    @State private var showAllPassages = false
    @State private var timerStart: Date? = nil
    @State private var timerResult: String? = nil
    @State private var lastDeleted: (card: MiningCard, index: Int)? = nil
    @State private var undoTask: Task<Void, Never>? = nil
    @State private var exportFailed = false
    @State private var sentenceOriginal: String? = nil
    @State private var sentenceTranslation: String? = nil
    @State private var sentenceFailed = false
    @State private var pendingSentence: [String] = []
    @AppStorage("mining.autoTranslate") private var autoTranslate = true
    /// 翻訳待ちの原形（先頭が処理中）。カードごとの進捗表示にも使う。
    @State private var pendingTranslations: [String] = []
    @State private var failedTranslations: Set<String> = []
    @State private var translationCache: [String: String] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var chipHitHeight: CGFloat = 44

    enum Mode: String, CaseIterable {
        case unknown = "未知語"
        case known = "既知語"
        case sentence = "文訳"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.spaceL) {
                    librarySection
                    inputSection
                    if !tokens.isEmpty { wordSection }
                    if let sentenceOriginal { sentenceSection(sentenceOriginal) }
                    if paragraphs.count > 1 { paragraphMemoSection }
                    if !store.cards.isEmpty { cardSection }
                }
                .padding(Theme.spaceM)
            }
            .background(Theme.pageBackground)
            .sensoryFeedback(.selection, trigger: store.cards.count)
            .background { translationRunner }
            .background { sentenceTranslationRunner }
            .navigationTitle("長文マイニング")
            .overlay(alignment: .bottom) {
                VStack(spacing: Theme.spaceS) {
                    if let addedNotice {
                        NoticeBanner(title: "問題集に追加しました", message: addedNotice) {
                            self.addedNotice = nil
                        }
                    }
                    if exportFailed {
                        NoticeBanner(title: "CSVを書き出せませんでした",
                                     message: "空き容量を確かめて、もう一度「CSVファイルとして書き出す」を押してください。カードはそのまま残っています。",
                                     systemImage: "exclamationmark.circle.fill",
                                     tint: Theme.danger) { exportFailed = false }
                    }
                    undoBar
                }
            }
            .sheet(item: $shareItem) { item in
                ShareSheet(items: [item.url])
            }
            .sheet(isPresented: $showAddToSet) {
                AddCardsToSetView { notice in
                    addedNotice = notice
                }
            }
        }
    }

    // MARK: 自動翻訳（iOS標準の端末内翻訳）

    @ViewBuilder
    private var translationRunner: some View {
        if #available(iOS 18, *) {
            TranslationRunner(
                pending: $pendingTranslations,
                onTranslated: { lemma, text in applyTranslation(lemma: lemma, text: text) },
                onFailed: { lemma in failedTranslations.insert(lemma) }
            )
        }
    }

    /// 意味が空のカードについて、原形の日本語訳を自動取得する。
    private func requestTranslation(for lemma: String) {
        guard autoTranslate, #available(iOS 18, *) else { return }
        let key = lemma.lowercased()
        guard !key.isEmpty else { return }
        if let cached = translationCache[key] {
            applyTranslation(lemma: lemma, text: cached)
            return
        }
        failedTranslations.remove(lemma)
        if !pendingTranslations.contains(lemma) {
            pendingTranslations.append(lemma)
        }
    }

    private func applyTranslation(lemma: String, text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            failedTranslations.insert(lemma)
            return
        }
        translationCache[lemma.lowercased()] = trimmed
        // すでに意味が入っているカードや、原形を直したカードは上書きしない。
        guard let index = store.cards.firstIndex(where: { $0.lemma == lemma }),
              store.cards[index].meaning.isEmpty else { return }
        store.cards[index].meaning = trimmed
    }

    private func requestTranslationsForEmptyCards() {
        for card in store.cards where card.meaning.isEmpty {
            requestTranslation(for: card.lemma)
        }
    }

    // MARK: 長文ライブラリ

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: Theme.spaceS) {
            HStack {
                SectionLabel(title: "長文ライブラリ",
                             detail: store.passages.isEmpty ? nil : "\(store.passages.count)件")
                Spacer()
                Button {
                    store.newPassage()
                    sentenceOriginal = nil
                    sentenceTranslation = nil
                } label: {
                    Label("新しい長文", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
            }
            TextField("タイトル（例: 北大2024 第1問）", text: $store.title)
                .textFieldStyle(.roundedBorder)
                .frame(minHeight: 44)
            if store.passages.isEmpty {
                Text("長文を貼ると自動で保存され、ここから開き直せます。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(showAllPassages ? store.passages
                            : Array(store.passages.prefix(3))) { passage in
                        Button {
                            store.openPassage(passage)
                            sentenceOriginal = nil
                            sentenceTranslation = nil
                        } label: {
                            HStack(spacing: Theme.spaceS) {
                                Image(systemName: passage.id == store.currentID
                                      ? "doc.text.fill" : "doc.text")
                                    .foregroundStyle(passage.id == store.currentID
                                                     ? Theme.accent : Color.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(passage.title.isEmpty ? passage.section : passage.title)
                                        .font(.subheadline.weight(passage.id == store.currentID ? .semibold : .regular))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Text(passageMeta(passage))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                        .lineLimit(1)
                                }
                                Spacer()
                                if passage.id == store.currentID {
                                    Text("開いています")
                                        .font(.caption)
                                        .foregroundStyle(Theme.accent)
                                }
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .pressable()
                        .contextMenu {
                            Button(role: .destructive) {
                                store.deletePassage(id: passage.id)
                            } label: {
                                Label("この長文を削除", systemImage: "trash")
                            }
                        }
                        if passage.id != (showAllPassages ? store.passages
                                          : Array(store.passages.prefix(3))).last?.id {
                            Divider()
                        }
                    }
                    if store.passages.count > 3 {
                        Divider()
                        Button(showAllPassages ? "閉じる" : "すべて表示（\(store.passages.count)件）") {
                            withAnimation(reduceMotion ? nil : Theme.spring) {
                                showAllPassages.toggle()
                            }
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .padding(.horizontal, Theme.spaceM)
                .background(Theme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.line, lineWidth: 1)
                )
            }
        }
    }

    private func passageMeta(_ passage: MiningPassage) -> String {
        var parts = [passage.updatedAt.formatted(date: .abbreviated, time: .omitted),
                     "\(passage.wordCount)語",
                     "カード\(passage.cards.count)枚"]
        if let wpm = passage.wpm { parts.append("\(wpm) wpm") }
        return parts.joined(separator: " ・ ")
    }

    // MARK: 文訳

    @ViewBuilder
    private var sentenceTranslationRunner: some View {
        if #available(iOS 18, *) {
            TranslationRunner(
                pending: $pendingSentence,
                onTranslated: { original, text in
                    if sentenceOriginal == original {
                        sentenceTranslation = text
                        sentenceFailed = false
                    }
                },
                onFailed: { original in
                    if sentenceOriginal == original { sentenceFailed = true }
                }
            )
        }
    }

    private func requestSentenceTranslation(_ sentence: String) {
        sentenceOriginal = sentence
        sentenceTranslation = nil
        sentenceFailed = false
        guard #available(iOS 18, *) else { sentenceFailed = true; return }
        if !pendingSentence.contains(sentence) {
            pendingSentence.append(sentence)
        }
    }

    private func sentenceSection(_ original: String) -> some View {
        Card {
            VStack(alignment: .leading, spacing: Theme.spaceS) {
                HStack {
                    SectionLabel(title: "文訳")
                    Spacer()
                    Button {
                        sentenceOriginal = nil
                        sentenceTranslation = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("文訳を閉じる")
                }
                Text(original)
                    .font(.subheadline)
                    .lineSpacing(3)
                    .textSelection(.enabled)
                if let sentenceTranslation {
                    Text(sentenceTranslation)
                        .font(.body)
                        .lineSpacing(4)
                        .textSelection(.enabled)
                } else if sentenceFailed {
                    Text("訳を取得できませんでした。iOS 18以降で、言語パックのダウンロードが必要です。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: Theme.spaceS) {
                        ProgressView().controlSize(.small)
                        Text("訳を取得中…").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    // MARK: 段落メモ

    private var paragraphs: [String] {
        store.text
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private var paragraphMemoSection: some View {
        VStack(alignment: .leading, spacing: Theme.spaceS) {
            SectionLabel(title: "段落メモ", detail: "\(paragraphs.count)段落")
            Text("各段落の主張を一言で。")
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { index, paragraph in
                Card {
                    VStack(alignment: .leading, spacing: Theme.spaceS) {
                        Text("第\(index + 1)段落：\(String(paragraph.prefix(60)))…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                        TextField("この段落の主張は？", text: memoBinding(index))
                            .textFieldStyle(.roundedBorder)
                            .frame(minHeight: 44)
                    }
                }
            }
        }
    }

    private func memoBinding(_ index: Int) -> Binding<String> {
        Binding(
            get: { index < store.paragraphMemos.count ? store.paragraphMemos[index] : "" },
            set: { value in
                while store.paragraphMemos.count <= index {
                    store.paragraphMemos.append("")
                }
                store.paragraphMemos[index] = value
            }
        )
    }

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: Theme.spaceS) {
            HStack {
                SectionLabel(title: "英文を貼り付け",
                             detail: store.text.isEmpty ? nil : "\(tokens.count)語")
                if store.text.isEmpty {
                    PasteButton(payloadType: String.self) { strings in
                        if let pasted = strings.first {
                            store.text = pasted
                        }
                    }
                    .buttonBorderShape(.capsule)
                    .tint(Theme.accent)
                    .frame(minHeight: 44)
                }
            }
            TextEditor(text: $store.text)
                .scrollContentBackground(.hidden)
                .font(.body)
                .lineSpacing(4)
                .frame(minHeight: 140)
                .overlay(alignment: .topLeading) {
                    if store.text.isEmpty {
                        Text("長文を貼り付けると、単語ごとの本文が出ます。")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .padding(.top, Theme.spaceS)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                }
                .padding(Theme.spaceS)
                .background(Theme.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.line, lineWidth: 1)
                )
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            HStack(spacing: Theme.spaceM) {
                Picker("モード", selection: Binding(get: { mode }, set: { modeRaw = $0.rawValue })) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
            }
            Text(mode == .unknown
                 ? "知らない単語をタップでカード化。もう一度で外れます。"
                 : mode == .known
                 ? "知っている単語をタップすると薄くなります。"
                 : "単語をタップすると文訳が出ます。")
                .font(.caption)
                .foregroundStyle(.secondary)
            timerRow
        }
    }

    /// 読解タイマー。読み始める前に開始し、読み終わったら止めるとwpmが出る。
    private var timerRow: some View {
        HStack(spacing: Theme.spaceM) {
            if let start = timerStart {
                TimelineView(.periodic(from: start, by: 1)) { context in
                    Text(elapsedText(from: start, to: context.date))
                        .font(.body.monospacedDigit())
                }
                Button("読み終わった") { finishTimer(start: start) }
                    .buttonStyle(.bordered)
                    .tint(Theme.accent)
            } else {
                Button {
                    timerResult = nil
                    timerStart = Date()
                } label: {
                    Label("読解タイマーを開始", systemImage: "timer")
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
                .disabled(tokens.isEmpty)
                if let timerResult {
                    Text(timerResult)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .frame(minHeight: 44)
    }

    private func elapsedText(from start: Date, to end: Date) -> String {
        let seconds = max(0, Int(end.timeIntervalSince(start)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    private func finishTimer(start: Date) {
        let seconds = Date().timeIntervalSince(start)
        timerStart = nil
        guard seconds >= 5, !tokens.isEmpty else {
            timerResult = "5秒以上読んでから止めると、速さが出ます"
            return
        }
        let wpm = Int((Double(tokens.count) / seconds * 60).rounded())
        store.wpm = wpm
        timerResult = "\(elapsedText(from: start, to: Date()))で\(tokens.count)語、\(wpm) wpm"
    }

    /// 未知語率と頻出未知語。既知語マークが進むほど率が下がる。
    private var unknownStats: (total: Int, known: Int, unknownDistinct: Int,
                               frequent: [(lemma: String, form: String,
                                           sentence: String, count: Int)]) {
        let all = tokens
        let knownCount = all.filter { store.knownWords.contains($0.lemma) }.count
        var counts: [String: (form: String, sentence: String, count: Int)] = [:]
        for token in all
        where !store.knownWords.contains(token.lemma)
            && !store.selectedLemmas.contains(token.lemma) {
            if var entry = counts[token.lemma] {
                entry.count += 1
                counts[token.lemma] = entry
            } else {
                counts[token.lemma] = (token.word, token.sentence, 1)
            }
        }
        let frequent = counts
            .map { (lemma: $0.key, form: $0.value.form,
                    sentence: $0.value.sentence, count: $0.value.count) }
            .filter { $0.count >= 2 }
            .sorted { $0.count > $1.count }
        return (all.count, knownCount, counts.count, Array(frequent.prefix(12)))
    }

    @ViewBuilder
    private var unknownStatsSection: some View {
        let stats = unknownStats
        if stats.total > 0 {
            let unknownRate = Double(stats.total - stats.known) / Double(stats.total)
            VStack(alignment: .leading, spacing: Theme.spaceS) {
                HStack(spacing: Theme.spaceM) {
                    Text("未知語率 \(Int((unknownRate * 100).rounded()))%")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                    Text("既知 \(stats.known)/\(stats.total)語・未知 \(stats.unknownDistinct)種")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Spacer()
                    if !stats.frequent.isEmpty {
                        Button("頻出をまとめてカード化") {
                            store.addCards(stats.frequent.map {
                                (lemma: $0.lemma, form: $0.form, sentence: $0.sentence)
                            })
                            requestTranslationsForEmptyCards()
                        }
                        .font(.caption.weight(.semibold))
                        .frame(minHeight: 44)
                    }
                }
                if !stats.frequent.isEmpty {
                    FlowLayout(spacing: 6) {
                        ForEach(stats.frequent, id: \.lemma) { entry in
                            Button {
                                store.addCards([(lemma: entry.lemma, form: entry.form,
                                                 sentence: entry.sentence)])
                                requestTranslation(for: entry.lemma)
                            } label: {
                                Text("\(entry.lemma) ×\(entry.count)")
                                    .font(.caption.monospacedDigit())
                                    .padding(.horizontal, 8)
                                    .frame(minHeight: 32)
                                    .background(Theme.accent.opacity(0.12))
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(entry.lemma)をカード化、\(entry.count)回出現")
                        }
                    }
                }
            }
            .padding(Theme.spaceM)
            .background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            )
        }
    }

    private var wordSection: some View {
        VStack(alignment: .leading, spacing: Theme.spaceS) {
            SectionLabel(title: "本文", detail: "カード\(store.cards.count)枚、既知語\(store.knownWords.count)語")
            FlowLayout(spacing: 6) {
                ForEach(Array(tokens.enumerated()), id: \.offset) { _, token in
                    wordChip(token)
                }
            }
            .padding(Theme.spaceM)
            .background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            )
            unknownStatsSection
            Toggle("未知語を際立たせる", isOn: $emphasizeUnknown)
                .font(.subheadline)
                .tint(Theme.accent)
                .frame(minHeight: 44)
            Toggle("カードに日本語訳を自動入力", isOn: $autoTranslate)
                .font(.subheadline)
                .tint(Theme.accent)
                .frame(minHeight: 44)
                .onChange(of: autoTranslate) { _, isOn in
                    if isOn { requestTranslationsForEmptyCards() }
                }
            if #unavailable(iOS 18) {
                Text("自動翻訳はiOS 18以降で使えます。意味は手入力してください。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func wordChip(_ token: Token) -> some View {
        let lemma = token.lemma
        let isSelected = store.selectedLemmas.contains(lemma)
        let isKnown = store.knownWords.contains(lemma)
        let isUnknown = !isSelected && !isKnown
        return Button {
            let wasSelected = isSelected
            if mode == .sentence {
                requestSentenceTranslation(token.sentence)
                return
            }
            withAnimation(reduceMotion ? nil : Theme.spring) {
                switch mode {
                case .unknown:
                    if token.isPhrase {
                        store.togglePhrase(lemma: token.lemma, form: token.word,
                                           sentence: token.sentence)
                    } else {
                        store.toggle(word: token.word, sentence: token.sentence)
                    }
                case .known:
                    if token.isPhrase {
                        store.toggleKnownPhrase(lemma: token.lemma)
                    } else {
                        store.toggleKnown(word: token.word)
                    }
                case .sentence:
                    break
                }
            }
            if mode == .unknown, !wasSelected {
                requestTranslation(for: lemma)
            }
        } label: {
            Text(token.word)
                .font(.body.weight(emphasizeUnknown && isUnknown ? .semibold : .regular))
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .foregroundStyle(isSelected ? Color.white
                                 : isKnown ? Color.secondary.opacity(emphasizeUnknown ? 0.35 : 0.55)
                                 : Color.primary)
                .underline(token.isPhrase && !isSelected, color: Theme.accent.opacity(0.6))
                .background(isSelected ? Theme.accent : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .frame(minHeight: chipHitHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSelected ? "\(token.word)、カードに入っています"
                            : isKnown ? "\(token.word)、既知語" : token.word)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var cardSection: some View {
        VStack(alignment: .leading, spacing: Theme.spaceS) {
            SectionLabel(title: "カード", detail: "\(store.cards.count)枚")
            Text("意味は空欄でも追加できます。")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: Theme.spaceS) {
                Text("セクション名").font(.subheadline).foregroundStyle(.secondary)
                TextField("例: 12月12日の長文", text: $store.section)
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: 44)
            }
            ForEach($store.cards) { $card in
                Card {
                    VStack(alignment: .leading, spacing: Theme.spaceS) {
                        HStack(alignment: .firstTextBaseline) {
                            TextField("原形", text: $card.lemma)
                                .font(.system(.title3, design: .serif).weight(.semibold))
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                            Spacer()
                            Button(role: .destructive) {
                                deleteCard(id: card.id)
                            } label: {
                                Image(systemName: "trash")
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("\(card.lemma)のカードを削除")
                        }
                        TextField("意味の例: 〜を弱める", text: $card.meaning)
                            .textFieldStyle(.roundedBorder)
                        if card.meaning.isEmpty, pendingTranslations.contains(card.lemma) {
                            HStack(spacing: Theme.spaceS) {
                                ProgressView()
                                    .controlSize(.small)
                                Text("訳を取得中…")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } else if card.meaning.isEmpty, failedTranslations.contains(card.lemma) {
                            HStack(spacing: Theme.spaceS) {
                                Text("訳を取得できませんでした。手入力してください。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Button("訳を再取得") {
                                    requestTranslation(for: card.lemma)
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                                .frame(minHeight: 44)
                            }
                        }
                        if !card.context.isEmpty {
                            Text(card.context)
                                .font(.caption)
                                .lineSpacing(3)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                    }
                }
            }
            Button {
                showAddToSet = true
            } label: {
                Label("カードを問題集に追加", systemImage: "books.vertical")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .primaryButton()
            Button {
                exportCSV()
            } label: {
                Label("CSVファイルとして書き出す", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .tint(Theme.accent)
        }
    }

    /// 削除は確認ダイアログではなく、取り消しで戻せる形にする。
    @ViewBuilder
    private var undoBar: some View {
        if let lastDeleted {
            HStack(spacing: Theme.spaceM) {
                Text("「\(lastDeleted.card.lemma)」のカードを削除しました")
                    .font(.subheadline)
                    .lineLimit(1)
                Button("取り消す") { restoreDeleted() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 44)
            }
            .padding(.horizontal, Theme.spaceM)
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Theme.line, lineWidth: 1))
            .padding(.horizontal, Theme.spaceM)
            .padding(.bottom, Theme.spaceS)
            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func deleteCard(id: String) {
        guard let index = store.cards.firstIndex(where: { $0.id == id }) else { return }
        let removed = store.cards[index]
        withAnimation(reduceMotion ? nil : Theme.spring) {
            store.cards.remove(at: index)
            lastDeleted = (card: removed, index: index)
        }
        undoTask?.cancel()
        undoTask = Task {
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : Theme.spring) {
                lastDeleted = nil
            }
        }
    }

    private func restoreDeleted() {
        guard let lastDeleted else { return }
        undoTask?.cancel()
        withAnimation(reduceMotion ? nil : Theme.spring) {
            store.cards.insert(lastDeleted.card,
                               at: min(lastDeleted.index, store.cards.count))
            self.lastDeleted = nil
        }
    }

    private func exportCSV() {
        let csv = store.makeCSV()
        if let url = DocStore.tempFile(name: "seigo-\(store.section).csv",
                                       data: Data(csv.utf8)) {
            shareItem = MiningShareItem(url: url)
        } else {
            exportFailed = true
        }
    }

    // MARK: トークン化

    struct Token {
        let word: String
        let sentence: String
        var lemma: String = ""
        var isPhrase: Bool = false
    }

    /// よく出る熟語・句動詞（原形の並び）。長いものを先に照合する。
    static let phrases: [[String]] = [
        ["look", "forward", "to"], ["come", "up", "with"], ["put", "up", "with"],
        ["get", "rid", "of"], ["take", "care", "of"], ["take", "part", "in"],
        ["make", "use", "of"], ["take", "advantage", "of"], ["in", "terms", "of"],
        ["in", "spite", "of"], ["because", "of"], ["instead", "of"], ["in", "order", "to"],
        ["as", "well", "as"], ["as", "soon", "as"], ["as", "long", "as"],
        ["in", "addition", "to"], ["in", "addition"], ["on", "the", "other", "hand"],
        ["for", "example"], ["for", "instance"], ["in", "fact"], ["in", "general"],
        ["in", "particular"], ["as", "a", "result"], ["in", "other", "words"],
        ["look", "up"], ["look", "into"], ["look", "after"], ["look", "for"],
        ["look", "at"], ["look", "like"], ["look", "out"], ["look", "back"],
        ["give", "up"], ["give", "in"], ["give", "away"], ["give", "off"],
        ["take", "off"], ["take", "on"], ["take", "over"], ["take", "place"],
        ["take", "into", "account"], ["take", "account", "of"],
        ["get", "up"], ["get", "on"], ["get", "off"], ["get", "over"], ["get", "through"],
        ["get", "along"], ["get", "away"], ["get", "back"], ["get", "out"],
        ["come", "up"], ["come", "out"], ["come", "back"], ["come", "across"],
        ["come", "from"], ["come", "to"], ["go", "on"], ["go", "through"], ["go", "back"],
        ["go", "out"], ["go", "over"], ["go", "ahead"],
        ["put", "on"], ["put", "off"], ["put", "out"], ["put", "forward"],
        ["set", "up"], ["set", "out"], ["set", "off"],
        ["bring", "about"], ["bring", "up"], ["bring", "out"],
        ["carry", "out"], ["carry", "on"],
        ["find", "out"], ["figure", "out"], ["point", "out"], ["work", "out"],
        ["turn", "out"], ["turn", "on"], ["turn", "off"], ["turn", "into"], ["turn", "to"],
        ["break", "down"], ["break", "out"], ["break", "into"],
        ["deal", "with"], ["cope", "with"], ["agree", "with"], ["compare", "with"],
        ["result", "in"], ["result", "from"], ["lead", "to"], ["contribute", "to"],
        ["refer", "to"], ["belong", "to"], ["apply", "to"], ["respond", "to"],
        ["depend", "on"], ["rely", "on"], ["focus", "on"], ["base", "on"],
        ["consist", "of"], ["be", "made", "of"], ["be", "made", "from"],
        ["be", "aware", "of"], ["be", "capable", "of"], ["be", "responsible", "for"],
        ["be", "likely", "to"], ["be", "able", "to"], ["be", "about", "to"],
        ["have", "to"], ["ought", "to"], ["used", "to"],
        ["account", "for"], ["allow", "for"], ["call", "for"], ["ask", "for"],
        ["pay", "attention", "to"], ["make", "sure"], ["make", "sense"],
        ["make", "a", "difference"], ["take", "a", "look"], ["have", "an", "effect", "on"],
        ["in", "charge", "of"], ["in", "favor", "of"], ["at", "least"], ["at", "most"],
        ["at", "first"], ["at", "last"], ["in", "advance"], ["in", "detail"],
        ["in", "common"], ["in", "danger"], ["in", "trouble"], ["on", "purpose"],
        ["by", "chance"], ["by", "far"], ["in", "the", "long", "run"],
        ["more", "or", "less"], ["so", "far"], ["so", "that"],
    ].sorted { $0.count > $1.count }

    /// 連続する単語トークンから熟語を1つにまとめる（同じ文の中だけ）。
    static func mergePhrases(_ tokens: [Token]) -> [Token] {
        var result: [Token] = []
        var i = 0
        while i < tokens.count {
            var matched: (length: Int, lemma: String)? = nil
            for phrase in phrases {
                let n = phrase.count
                guard i + n <= tokens.count else { continue }
                let slice = tokens[i..<(i + n)]
                guard slice.allSatisfy({ $0.sentence == tokens[i].sentence }) else { continue }
                if zip(slice, phrase).allSatisfy({ Lemmatizer.lemma(of: $0.word) == $1 }) {
                    matched = (n, phrase.joined(separator: " "))
                    break
                }
            }
            if let matched {
                let slice = tokens[i..<(i + matched.length)]
                result.append(Token(word: slice.map(\.word).joined(separator: " "),
                                    sentence: tokens[i].sentence,
                                    lemma: matched.lemma, isPhrase: true))
                i += matched.length
            } else {
                result.append(Token(word: tokens[i].word, sentence: tokens[i].sentence,
                                    lemma: Lemmatizer.lemma(of: tokens[i].word)))
                i += 1
            }
        }
        return result
    }

    private var tokens: [Token] {
        Self.tokenize(store.text)
    }

    static func tokenize(_ text: String) -> [Token] {
        // 文に分割してから単語を拾う（文脈文をカードに付けるため）
        var sentences: [String] = []
        var current = ""
        for ch in text {
            current.append(ch)
            if ch == "." || ch == "!" || ch == "?" || ch == "\n" {
                let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { sentences.append(trimmed) }
                current = ""
            }
        }
        let rest = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !rest.isEmpty { sentences.append(rest) }

        var result: [Token] = []
        let pattern = "[A-Za-z]+(?:'[A-Za-z]+)?"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        for sentence in sentences {
            let range = NSRange(sentence.startIndex..., in: sentence)
            for match in regex.matches(in: sentence, range: range) {
                if let r = Range(match.range, in: sentence) {
                    result.append(Token(word: String(sentence[r]), sentence: sentence))
                }
            }
        }
        return mergePhrases(result)
    }
}

// MARK: - 翻訳実行（iOS 18以降、端末内翻訳）

/// キューの先頭から順に英→日翻訳する。言語パックが未ダウンロードの場合は
/// prepareTranslation() でシステムのダウンロード導線が出る。
@available(iOS 18, *)
private struct TranslationRunner: View {
    @Binding var pending: [String]
    var onTranslated: (String, String) -> Void
    var onFailed: (String) -> Void

    @State private var configuration: TranslationSession.Configuration? = nil

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .onChange(of: pending) { _, queue in
                if !queue.isEmpty, configuration == nil {
                    configuration = TranslationSession.Configuration(
                        source: Locale.Language(identifier: "en"),
                        target: Locale.Language(identifier: "ja")
                    )
                }
            }
            .translationTask(configuration) { session in
                await runQueue(session: session)
            }
    }

    @MainActor
    private func runQueue(session: TranslationSession) async {
        defer { configuration = nil }
        do {
            try await session.prepareTranslation()
        } catch {
            // 言語パックのダウンロードを断った場合など。待機分をすべて失敗にする。
            let queued = pending
            pending = []
            for lemma in queued { onFailed(lemma) }
            return
        }
        while let lemma = pending.first {
            do {
                let response = try await session.translate(lemma)
                onTranslated(lemma, response.targetText)
            } catch {
                onFailed(lemma)
            }
            if pending.first == lemma {
                pending.removeFirst()
            }
        }
    }
}
