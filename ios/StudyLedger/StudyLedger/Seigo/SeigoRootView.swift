import SwiftUI

struct SeigoRootView: View {
    @EnvironmentObject private var store: SetStore
    @State private var path: [String] = []
    @State private var savedSession: SavedQuizSession? = nil
    @State private var showPicker = false
    @State private var importError: String? = nil
    @State private var importNotice: String? = nil
    @State private var isImporting = false
    @State private var activeSheet: ActiveSheet? = nil
    @State private var renameText = ""
    @State private var editMode: EditMode = .inactive
    @State private var selectedIDs: Set<String> = []
    @State private var shareItem: ShareItem? = nil
    @State private var showRestorePicker = false
    @State private var showStats = false
    @State private var pendingRestore: PendingRestore? = nil
    @State private var showNewSet = false
    @State private var newSetName = ""
    @State private var query = ""
    @State private var sortByWrong = false

    private var visibleSets: [LoadedSet] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        var sets = q.isEmpty ? store.sets
            : store.sets.filter { $0.name.lowercased().contains(q) }
        if sortByWrong {
            sets.sort { $0.wrongRemaining > $1.wrongRemaining }
        }
        return sets
    }

    private struct ShareItem: Identifiable {
        let id = UUID()
        let url: URL
    }

    private struct PendingRestore: Identifiable {
        let id = UUID()
        let data: Data
        let setCount: Int
    }

    private enum ActiveSheet: Identifiable {
        case rename(LoadedSet)
        case merge(LoadedSet)

        var id: String {
            switch self {
            case .rename(let set): return "rename-" + set.id
            case .merge(let set): return "merge-" + set.id
            }
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if store.sets.isEmpty {
                    ContentUnavailableView {
                        Label("問題集がありません", systemImage: "books.vertical")
                    } description: {
                        Text("自分で問題集を作って問題を追加するか、CSV / ZIPを読み込めます。")
                    } actions: {
                        Button {
                            showNewSet = true
                        } label: {
                            Text("新しい問題集を作る")
                        }
                        .primaryButton()
                        Button {
                            showPicker = true
                        } label: {
                            Text("CSV / ZIPを読み込む")
                        }
                        .buttonStyle(.bordered)
                    }
                } else if !query.isEmpty && visibleSets.isEmpty {
                    ContentUnavailableView.search(text: query)
                        .background(Theme.pageBackground)
                } else {
                    List(selection: $selectedIDs) {
                        if let savedSession,
                           let set = store.sets.first(where: { $0.id == savedSession.setID }) {
                            Section("続きから解く") {
                                Button {
                                    path = ["resume:" + set.id]
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "arrow.uturn.forward")
                                            .foregroundStyle(Theme.accent)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(set.name)
                                                .font(.body.weight(.medium))
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)
                                            Text("\(min(savedSession.index + 1, savedSession.numbers.count)) / \(savedSession.numbers.count)問目で止まっています")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .monospacedDigit()
                                            ProgressTrack(fraction: Double(savedSession.results.count)
                                                          / Double(max(savedSession.numbers.count, 1)))
                                                .frame(maxWidth: 180)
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
                        Section {
                        ForEach(visibleSets) { set in
                            NavigationLink {
                                SetupView(store: store, setID: set.id)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(set.name)
                                        .font(.headline)
                                        .lineLimit(1)
                                    HStack(spacing: 12) {
                                        Text("全\(set.questions.count)問")
                                        if set.wrongRemaining > 0 {
                                            Label("間違い残り \(set.wrongRemaining)問",
                                                  systemImage: "arrow.counterclockwise")
                                                .foregroundStyle(Theme.incorrect)
                                        }
                                        if set.starredCount > 0 {
                                            Label("\(set.starredCount)問", systemImage: "star.fill")
                                                .foregroundStyle(Theme.star)
                                        }
                                    }
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                }
                            }
                            .tag(set.id)
                            .swipeActions(edge: .leading) {
                                if let savedSession, savedSession.setID == set.id {
                                    Button {
                                        path = ["resume:" + set.id]
                                    } label: {
                                        Label("続きから", systemImage: "play.fill")
                                    }
                                    .tint(Theme.accent)
                                }
                            }
                            .contextMenu {
                                Button {
                                    renameText = set.name
                                    activeSheet = .rename(set)
                                } label: {
                                    Label("名前を変更", systemImage: "pencil")
                                }
                                Button {
                                    store.duplicateSet(id: set.id)
                                } label: {
                                    Label("複製する", systemImage: "doc.on.doc")
                                }
                                if store.sets.count >= 2 {
                                    Button {
                                        activeSheet = .merge(set)
                                    } label: {
                                        Label("他の問題集と合わせる", systemImage: "square.stack.3d.up")
                                    }
                                }
                                Button(role: .destructive) {
                                    store.deleteSet(id: set.id)
                                } label: {
                                    Label("削除", systemImage: "trash")
                                }
                            }
                        }
                        .onDelete { offsets in
                            for i in offsets {
                                store.deleteSet(id: visibleSets[i].id)
                            }
                        }
                        }
                    }
                    .sheet(item: $activeSheet) { sheet in
                        switch sheet {
                        case .rename(let set):
                            renameView(set)
                        case .merge(let set):
                            mergeView(set)
                        }
                    }
                }
            }
            .ledgerBackground()
            .navigationTitle("問題集")
            .searchable(text: $query, prompt: "問題集を探す")
            .navigationDestination(isPresented: $showStats) {
                StatsView()
            }
            .navigationDestination(isPresented: $showNewSet) {
                newSetView
            }
            // 文字列パスの遷移先はNavigationStackの中に登録しないと未解決になり、
            // 警告アイコンだけの黒画面になる（ホームの「続きから」がこれだった）
            .navigationDestination(for: String.self) { value in
                if value.hasPrefix("resume:") {
                    SetupView(store: store,
                              setID: String(value.dropFirst("resume:".count)),
                              autoResume: true,
                              onQuitToHome: { path = [] })
                } else {
                    SetupView(store: store, setID: value,
                              onQuitToHome: { path = [] })
                }
            }
            .environment(\.editMode, $editMode)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !store.sets.isEmpty {
                        Button(editMode == .active ? "完了" : "選択") {
                            if editMode == .active {
                                editMode = .inactive
                                selectedIDs = []
                            } else {
                                editMode = .active
                            }
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showNewSet = true
                        } label: {
                            Label("新しい問題集を作る", systemImage: "square.and.pencil")
                        }
                        Button {
                            showPicker = true
                        } label: {
                            Label("CSV / ZIPを読み込む", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Label("追加", systemImage: "plus")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            sortByWrong.toggle()
                        } label: {
                            Label(sortByWrong ? "元の順に戻す" : "間違い残りが多い順",
                                  systemImage: "arrow.up.arrow.down")
                        }
                        Button {
                            showStats = true
                        } label: {
                            Label("統計を見る", systemImage: "chart.bar")
                        }
                        Button {
                            do {
                                shareItem = ShareItem(url: try store.makeBackupFile())
                            } catch {
                                importError = error.localizedDescription
                            }
                        } label: {
                            Label("バックアップを書き出す", systemImage: "square.and.arrow.up")
                        }
                        .disabled(store.sets.isEmpty)
                        Button {
                            showRestorePicker = true
                        } label: {
                            Label("バックアップから復元", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Label("バックアップ", systemImage: "ellipsis.circle")
                    }
                }
                if editMode == .active {
                    ToolbarItem(placement: .bottomBar) {
                        HStack {
                            Text("\(selectedIDs.count)件選択中")
                                .font(.subheadline)
                            Spacer()
                            Button("全部で作る") { createCombined(filter: .all) }
                                .disabled(selectedIDs.isEmpty)
                            Button("間違いだけ") { createCombined(filter: .wrong) }
                                .disabled(selectedIDs.isEmpty)
                            Button("スターだけ") { createCombined(filter: .starred) }
                                .disabled(selectedIDs.isEmpty)
                        }
                    }
                }
            }
            .sheet(isPresented: $showPicker) {
                DocumentPicker { url in
                    showPicker = false
                    importFile(url)
                } onCancel: {
                    showPicker = false
                }
            }
            .sheet(item: $shareItem) { item in
                ActivityView(activityItems: [item.url])
            }
            .sheet(isPresented: $showRestorePicker) {
                DocumentPicker { url in
                    showRestorePicker = false
                    pickRestoreFile(url)
                } onCancel: {
                    showRestorePicker = false
                }
            }
            .alert("バックアップから復元しますか？", isPresented: Binding(
                get: { pendingRestore != nil },
                set: { if !$0 { pendingRestore = nil } }
            )) {
                Button("キャンセル", role: .cancel) { pendingRestore = nil }
                Button("復元する") {
                    if let pending = pendingRestore {
                        do {
                            let count = try store.restoreBackup(data: pending.data)
                            importNotice = "バックアップから\(count)件の問題集を復元しました（同じ問題集は成績ごと上書きされます）"
                        } catch {
                            importError = error.localizedDescription
                        }
                    }
                    pendingRestore = nil
                }
            } message: {
                Text("\(pendingRestore?.setCount ?? 0)件の問題集が見つかりました。同じ問題集がすでにある場合は、成績ごとバックアップの内容で上書きされます。")
            }
            .overlay {
                if isImporting { LoadingOverlay(text: "読み込み中…") }
            }
            .overlay(alignment: .bottom) {
                VStack(spacing: Theme.spaceS) {
                    if let importError {
                        NoticeBanner(title: "読み込めませんでした", message: importError,
                                     systemImage: "exclamationmark.circle.fill",
                                     tint: Theme.danger) { self.importError = nil }
                    }
                    if let importNotice {
                        NoticeBanner(title: "お知らせ", message: importNotice) {
                            self.importNotice = nil
                        }
                    }
                }
            }
        }
        .onAppear { savedSession = QuizSessionStore.load() }
        .onChange(of: path) { _, newPath in
            if newPath.isEmpty {
                savedSession = QuizSessionStore.load()
            }
        }
    }

    // MARK: - 新規作成（ZIPなし）

    private var newSetView: some View {
            Form {
                Section("問題集の名前") {
                    TextField("例: 自分用英単語", text: $newSetName)
                }
                Section {
                    Text("作ったあと、その問題集を開いて「問題を追加」から表面・裏面・解説を入れられます。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .ledgerBackground()
            .navigationTitle("新しい問題集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { showNewSet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("作る") {
                        let name = newSetName.trimmingCharacters(in: .whitespacesAndNewlines)
                        showNewSet = false
                        newSetName = ""
                        if let created = try? store.addSet(name: name, questions: []) {
                            path = [created.id]
                        }
                    }
                    .disabled(newSetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
    }

    // MARK: - 名前変更

    private func renameView(_ set: LoadedSet) -> some View {
        NavigationStack {
            Form {
                Section("問題集の名前") {
                    TextField("名前", text: $renameText)
                }
                Section {
                    Text("元の名前: \(set.name)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .ledgerBackground()
            .navigationTitle("名前を変更")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { activeSheet = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        store.renameSet(id: set.id, name: renameText)
                        activeSheet = nil
                    }
                    .disabled(renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    // MARK: - マージ

    private func mergeView(_ source: LoadedSet) -> some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.sets.filter { $0.id != source.id }) { other in
                        Button {
                            store.mergeSets(firstID: source.id, secondID: other.id)
                            activeSheet = nil
                            importNotice = "「\(source.name)」と「\(other.name)」を合わせた新しい問題集を作りました。元の2つはそのまま残っています（問題番号は先頭から振り直しました）"
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(other.name)
                                        .foregroundStyle(.primary)
                                    Text("全\(other.questions.count)問")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                } header: {
                    Text("「\(source.name)」（\(source.questions.count)問）と合わせる相手")
                }
            }
            .ledgerBackground()
            .navigationTitle("問題集を合わせる")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { activeSheet = nil }
                }
            }
        }
    }

    // MARK: - 読み込み

    private func importFile(_ url: URL) {
        isImporting = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let data = try Data(contentsOf: url)
                let head = [UInt8](data.prefix(2))
                let isZip = url.pathExtension.lowercased() == "zip" || head == [0x50, 0x4B]
                if isZip {
                    let zipName = url.deletingPathExtension().lastPathComponent
                    let result = try ZipImporter.extractQuestionSets(data: data, zipName: zipName)
                    DispatchQueue.main.async {
                        finishZipImport(result: result)
                    }
                } else {
                    let questions = try CSVParser.parse(data: data)
                    let name = url.deletingPathExtension().lastPathComponent
                    DispatchQueue.main.async {
                        do {
                            try store.addSet(name: name, questions: questions,
                                             sections: CSVParser.sectionNames(of: questions))
                            importNotice = "「\(name)」（\(questions.count)問）を追加しました"
                        } catch {
                            importError = error.localizedDescription
                        }
                        isImporting = false
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    importError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                    isImporting = false
                }
            }
        }
    }

    private func finishZipImport(result: (sets: [ImportedSet],
                                           failures: [(name: String, message: String)])) {
        var added: [(name: String, count: Int, sections: Int)] = []
        for item in result.sets {
            do {
                try store.addSet(name: item.name, questions: item.questions, sections: item.sections)
                added.append((name: item.name, count: item.questions.count, sections: item.sections.count))
            } catch {
                // 保存に失敗したものは失敗扱いにする
            }
        }
        var parts: [String] = []
        if added.count == 1 {
            if added[0].sections > 0 {
                parts.append("「\(added[0].name)」（\(added[0].count)問・\(added[0].sections)セクション）を追加しました")
            } else {
                parts.append("「\(added[0].name)」（\(added[0].count)問）を追加しました")
            }
        } else if added.count > 1 {
            parts.append("\(added.count)件の問題集（合計\(added.reduce(0) { $0 + $1.count })問）を追加しました")
        }
        if !result.failures.isEmpty {
            parts.append("読めなかったファイル: " + result.failures.map { $0.name }.joined(separator: "、"))
        }
        if added.isEmpty {
            importError = result.failures.first?.message ?? "読み込めませんでした"
        } else {
            importNotice = parts.joined(separator: "\n")
        }
        isImporting = false
    }

    // MARK: - 複数選択から新規リスト

    private func createCombined(filter: SetCombineFilter) {
        let ids = store.sets.map { $0.id }.filter { selectedIDs.contains($0) }
        let name: String
        let emptyMessage: String
        switch filter {
        case .all:
            name = "まとめ（\(ids.count)件）"
            emptyMessage = "選択した問題集に問題がないため、リストは作りませんでした"
        case .wrong:
            name = "間違いまとめ（\(ids.count)件）"
            emptyMessage = "選択した問題集に、間違えた問題がまだないため、リストは作りませんでした"
        case .starred:
            name = "スターまとめ（\(ids.count)件）"
            emptyMessage = "選択した問題集に、スター付きの問題がまだないため、リストは作りませんでした"
        }
        let count = store.createSetFromSets(ids: ids, filter: filter, name: name)
        editMode = .inactive
        selectedIDs = []
        importNotice = count > 0
            ? "新しい問題集「\(name)」（\(count)問）を作りました"
            : emptyMessage
    }

}


extension SeigoRootView {
    fileprivate func pickRestoreFile(_ url: URL) {
        guard let data = try? Data(contentsOf: url) else {
            importError = "ファイルが読み込めませんでした"
            return
        }
        let count = store.inspectBackup(data: data)
        if count == 0 {
            importError = "このファイルは問題集のバックアップではないようです"
        } else {
            pendingRestore = PendingRestore(data: data, setCount: count)
        }
    }
}

/// 共有シート（UIActivityViewController）
struct ActivityView: UIViewControllerRepresentable {
    var activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
