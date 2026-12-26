import SwiftUI

/// セクションの大分類ごとのまとまり（階層が無い場合は name が nil の1グループ）
private struct SectionGroup: Identifiable {
    var name: String?
    var sections: [String]
    var id: String { name ?? "__flat__" }
}

/// 問題集内のセクション（章分け）を作成・名前変更・削除する画面。
/// 問題の振り分けは「問題一覧・編集」で各問題を開いてセクションを選ぶ。
/// 「リスト作成」モードでは、セクションを複数選んで新しい問題集を作れる。
struct SectionListView: View {
    @ObservedObject var store: SetStore
    let setID: String

    @State private var newName = ""
    @State private var newStartText = ""
    @State private var newEndText = ""
    @State private var assignSectionName = ""
    @State private var assignStartText = ""
    @State private var assignEndText = ""
    @State private var renaming: String? = nil
    @State private var renameText = ""

    // リスト作成モード
    @State private var selecting = false
    @State private var checked: Set<String> = []
    @State private var includeUnassigned = false
    @State private var showNameForm = false
    @State private var newListName = ""
    @State private var createdMessage: String? = nil

    private var set: LoadedSet? {
        store.sets.first { $0.id == setID }
    }

    private func questionCount(for section: String, in set: LoadedSet) -> Int {
        set.questions.filter { $0.section == section }.count
    }

    private func groups(of set: LoadedSet) -> [SectionGroup] {
        if !set.sections.contains(where: { $0.contains(" / ") }) {
            return [SectionGroup(name: nil, sections: set.sections)]
        }
        var order: [String] = []
        var map: [String: [String]] = [:]
        for s in set.sections {
            let g = s.components(separatedBy: " / ").first ?? s
            if map[g] == nil {
                order.append(g)
            }
            map[g, default: []].append(s)
        }
        return order.map { SectionGroup(name: $0, sections: map[$0] ?? []) }
    }

    private var checkedQuestionCount: Int {
        guard let set else { return 0 }
        return set.questions.filter { q in
            if let s = q.section, !s.isEmpty {
                return checked.contains(s)
            }
            return includeUnassigned
        }.count
    }

    var body: some View {
        Group {
            if let set {
                List {
                    if !selecting {
                        Section("新しいセクション") {
                            TextField("セクション名（例: 第1章）", text: $newName)
                            HStack {
                                Text("番号で割り当て（任意）")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                TextField("開始", text: $newStartText)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 52)
                                Text("〜")
                                TextField("終了", text: $newEndText)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 52)
                            }
                            Button("追加") {
                                let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                                store.addSection(setID: setID, name: name)
                                if let f = Int(newStartText), let t = Int(newEndText) {
                                    store.assignSectionRange(setID: setID, section: name, from: f, to: t)
                                }
                                newName = ""
                                newStartText = ""
                                newEndText = ""
                            }
                            .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                      || set.sections.contains(newName.trimmingCharacters(in: .whitespacesAndNewlines)))
                        }

                        Section("番号で割り当てる") {
                            if set.sections.isEmpty {
                                Text("先にセクションを作ってください")
                                    .foregroundStyle(.secondary)
                            } else {
                                Picker("セクション", selection: $assignSectionName) {
                                    ForEach(set.sections, id: \.self) { name in
                                        Text(name).tag(name)
                                    }
                                }
                                HStack {
                                    Text("範囲")
                                    Spacer()
                                    TextField("開始", text: $assignStartText)
                                        .keyboardType(.numberPad)
                                        .multilineTextAlignment(.trailing)
                                        .frame(width: 52)
                                    Text("〜")
                                    TextField("終了", text: $assignEndText)
                                        .keyboardType(.numberPad)
                                        .multilineTextAlignment(.trailing)
                                        .frame(width: 52)
                                }
                                Button("この範囲を割り当てる") {
                                    if let f = Int(assignStartText), let t = Int(assignEndText), !assignSectionName.isEmpty {
                                        store.assignSectionRange(setID: setID, section: assignSectionName, from: f, to: t)
                                    }
                                }
                                .disabled(Int(assignStartText) == nil || Int(assignEndText) == nil || assignSectionName.isEmpty)
                                Text("この問題集は No.\(set.minNumber)〜\(set.maxNumber) です")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Section("セクション一覧") {
                        ForEach(groups(of: set)) { group in
                            if selecting, let groupName = group.name {
                                HStack {
                                    Text(groupName)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                    Spacer()
                                    let allChecked = group.sections.allSatisfy { checked.contains($0) }
                                    Button(allChecked ? "解除" : "全て選択") {
                                        if allChecked {
                                            for s in group.sections { checked.remove(s) }
                                        } else {
                                            for s in group.sections { checked.insert(s) }
                                        }
                                    }
                                    .font(.caption)
                                }
                            }
                            ForEach(group.sections, id: \.self) { name in
                                if selecting {
                                    Button {
                                        if checked.contains(name) {
                                            checked.remove(name)
                                        } else {
                                            checked.insert(name)
                                        }
                                    } label: {
                                        HStack {
                                            Image(systemName: checked.contains(name) ? "checkmark.circle.fill" : "circle")
                                                .foregroundStyle(checked.contains(name) ? Theme.accent : Color.secondary)
                                            Text(name)
                                                .foregroundStyle(.primary)
                                            Spacer()
                                            Text("\(questionCount(for: name, in: set))問")
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                } else {
                                    HStack {
                                        Text(name)
                                        Spacer()
                                        Text("\(questionCount(for: name, in: set))問")
                                            .font(.subheadline.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            store.deleteSection(setID: setID, name: name)
                                        } label: {
                                            Label("削除", systemImage: "trash")
                                        }
                                        Button {
                                            renaming = name
                                            renameText = name
                                        } label: {
                                            Label("名前変更", systemImage: "pencil")
                                        }
                                        .tint(Theme.accent)
                                    }
                                }
                            }
                        }
                        let unassigned = set.questions.filter { $0.section == nil || $0.section == "" }.count
                        if unassigned > 0 {
                            if selecting {
                                Button {
                                    includeUnassigned.toggle()
                                } label: {
                                    HStack {
                                        Image(systemName: includeUnassigned ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(includeUnassigned ? Theme.accent : Color.secondary)
                                        Text("未分類")
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Text("\(unassigned)問")
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            } else {
                                HStack {
                                    Text("未分類")
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("\(unassigned)問")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    if !selecting {
                        Section {
                            Text("振り分けは「問題一覧・編集」から。削除しても問題は未分類に戻るだけです。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } else {
                ContentUnavailableView("問題集が見つかりません", systemImage: "questionmark.folder")
            }
        }
        .ledgerBackground()
        .navigationTitle("セクションを管理")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if set != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(selecting ? "キャンセル" : "リスト作成") {
                        selecting.toggle()
                        if !selecting {
                            checked = []
                            includeUnassigned = false
                            showNameForm = false
                        }
                    }
                }
            }
            if selecting {
                ToolbarItem(placement: .bottomBar) {
                    HStack {
                        Text("\(checked.count + (includeUnassigned ? 1 : 0))件選択中・\(checkedQuestionCount)問")
                            .font(.subheadline)
                        Spacer()
                        Button("新しいリストを作成") {
                            newListName = "\(set?.name ?? "問題集") 抜粋"
                            showNameForm = true
                        }
                        .disabled(checkedQuestionCount == 0)
                        .fontWeight(.semibold)
                    }
                }
            }
        }
        .onAppear {
            if assignSectionName.isEmpty {
                assignSectionName = set?.sections.first ?? ""
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let renaming {
                VStack(alignment: .leading, spacing: Theme.spaceS) {
                    Text("セクション名を変更").font(.subheadline.weight(.semibold))
                    TextField("セクション名", text: $renameText)
                        .textFieldStyle(.roundedBorder)
                    HStack {
                        Button("キャンセル", role: .cancel) { self.renaming = nil }
                        Spacer()
                        Button("保存") {
                            store.renameSection(setID: setID, old: renaming, new: renameText)
                            self.renaming = nil
                        }
                        .fontWeight(.semibold)
                        .disabled(renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .padding(Theme.spaceM)
                .background(.regularMaterial)
            } else if selecting && showNameForm, let set {
                VStack(alignment: .leading, spacing: Theme.spaceS) {
                    Text("新しいリストを作成").font(.subheadline.weight(.semibold))
                    TextField("名前", text: $newListName)
                        .textFieldStyle(.roundedBorder)
                    Text("選んだセクションの問題（\(checkedQuestionCount)問）だけを抜き出します。問題番号は振り直し、成績は引き継ぎません。元の問題集は残ります。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack {
                        Button("キャンセル", role: .cancel) { showNameForm = false }
                        Spacer()
                        Button("作成") { createList(from: set) }
                            .fontWeight(.semibold)
                            .disabled(checkedQuestionCount == 0)
                    }
                }
                .padding(Theme.spaceM)
                .background(.regularMaterial)
            }
        }
        .overlay(alignment: .bottom) {
            if let createdMessage {
                NoticeBanner(title: "作成しました", message: createdMessage) {
                    self.createdMessage = nil
                }
            }
        }
    }

    private func createList(from set: LoadedSet) {
        let trimmed = newListName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.isEmpty ? "\(set.name) 抜粋" : trimmed
        let count = store.createSetFromSections(
            setID: setID,
            sectionNames: checked,
            includeUnassigned: includeUnassigned,
            name: name
        )
        showNameForm = false
        if count > 0 {
            createdMessage = "新しいリスト「\(name)」（\(count)問）を作成しました。「リスト」のタブにあります。"
            selecting = false
            checked = []
            includeUnassigned = false
        }
    }
}
