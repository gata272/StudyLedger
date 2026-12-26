import SwiftUI

/// 長文マイニングのカードを、ファイルを書き出さずに問題集へ直接追加するシート。
/// 新しい問題集として作るか、既存の問題集の末尾に足すかを選ぶ。
struct AddCardsToSetView: View {
    @EnvironmentObject private var setStore: SetStore
    @EnvironmentObject private var miningStore: MiningStore
    @Environment(\.dismiss) private var dismiss

    /// 追加が終わったら結果の文を渡す
    var onDone: (String) -> Void

    @State private var newSetName: String = ""
    @State private var errorText: String? = nil

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("カード\(miningStore.cards.count)枚 ・ セクション「\(miningStore.section)」")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section("新しい問題集として追加") {
                    TextField("問題集の名前", text: $newSetName)
                        .frame(minHeight: 44)
                    Button {
                        addAsNewSet()
                    } label: {
                        Label("新しい問題集を作る", systemImage: "plus.square.on.square")
                            .frame(minHeight: 44)
                    }
                    .disabled(miningStore.cards.isEmpty)
                }

                if !setStore.sets.isEmpty {
                    Section("既存の問題集に追加") {
                        ForEach(setStore.sets) { set in
                            Button {
                                append(to: set)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(set.name)
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                        Text("全\(set.questions.count)問")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "plus.circle")
                                        .foregroundStyle(Theme.accent)
                                }
                                .frame(minHeight: 44)
                            }
                        }
                    }
                }

                if let errorText {
                    Section {
                        Text(errorText)
                            .font(.subheadline)
                            .foregroundStyle(Theme.accent)
                    }
                }
            }
            .ledgerBackground()
            .navigationTitle("カードを問題集に追加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
            }
            .onAppear {
                if newSetName.isEmpty {
                    newSetName = miningStore.section
                }
            }
        }
    }

    /// カードを正誤トレーナーの問題に変換する。
    /// 表面=原形、裏面=意味、解説=文脈文（無ければ出現形）、セクション=長文のセクション名。
    private func questionsFromCards() -> [Question] {
        miningStore.cards.enumerated().map { index, card in
            let explanation = card.context.isEmpty
                ? card.forms.joined(separator: " / ")
                : card.context
            return Question(number: index + 1,
                            front: card.lemma,
                            back: card.meaning,
                            explanation: explanation,
                            section: miningStore.section.isEmpty ? nil : miningStore.section)
        }
    }

    private func addAsNewSet() {
        let name = newSetName.trimmingCharacters(in: .whitespacesAndNewlines)
        let questions = questionsFromCards()
        guard !questions.isEmpty else { return }
        do {
            let sections = miningStore.section.isEmpty ? [] : [miningStore.section]
            let set = try setStore.addSet(name: name.isEmpty ? miningStore.section : name,
                                          questions: questions,
                                          sections: sections)
            onDone("「\(set.name)」を\(questions.count)問で作りました。問題集タブからそのまま解けます。")
            dismiss()
        } catch {
            errorText = "保存できませんでした。空き容量を確かめて、もう一度お試しください。カードはそのまま残っています。"
        }
    }

    private func append(to set: LoadedSet) {
        let result = setStore.appendQuestions(id: set.id, questions: questionsFromCards())
        if result.added == 0 {
            errorText = "追加できるカードがありませんでした。同じ見出し語が「\(set.name)」にすでに入っています。"
            return
        }
        var notice = "「\(set.name)」に\(result.added)問を追加しました。"
        if result.skipped > 0 {
            notice += "同じ見出し語の\(result.skipped)枚は飛ばしました。"
        }
        onDone(notice)
        dismiss()
    }
}
