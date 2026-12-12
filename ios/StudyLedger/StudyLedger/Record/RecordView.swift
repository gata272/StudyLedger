import SwiftUI

/// 「記録」タブ。勉強タイマー／手入力で時間を記録し、履歴を見る。
struct RecordView: View {
    @EnvironmentObject private var store: StudyStore
    @State private var mode: Int = 0   // 0=タイマー 1=手入力
    @State private var manualMinutes: Int = 30
    @State private var manualSubject: String = "数学ⅠA"
    @State private var manualDate: Date = Date()
    @State private var recorded: RecordResult?

    var body: some View {
        NavigationStack {
            List {
                summarySection

                Section {
                    Picker("記録方法", selection: $mode) {
                        Text("タイマー").tag(0)
                        Text("手入力").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .frame(minHeight: 44)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                if mode == 0 {
                    timerSection
                } else {
                    manualSection
                }

                historySection
            }
            .navigationTitle("記録")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $recorded) { result in
                RecordSheet(result: result)
            }
        }
    }

    // MARK: - 今日の数字

    private var summarySection: some View {
        Section {
            HStack(spacing: Theme.spaceL) {
                summaryItem(value: SFmt.minutes(store.todayMinutes), label: "今日の勉強")
                summaryItem(value: "\(store.currentStreak)日", label: "連続")
                summaryItem(value: SFmt.minutes(store.state.totalMinutes), label: "累計")
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        }
    }

    private func summaryItem(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 科目チップ

    private func subjectChips(selection: Binding<String>) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Subjects.all, id: \.self) { subject in
                    let selected = selection.wrappedValue == subject
                    Button {
                        selection.wrappedValue = subject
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
            .padding(.vertical, 2)
        }
    }

    // MARK: - タイマー

    private var timerSection: some View {
        Section("タイマーで計る") {
            subjectChips(selection: $store.timerSubject)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

            TimelineView(.periodic(from: Date(), by: 1)) { context in
                Text(SFmt.clock(seconds: store.timerElapsed(now: context.date)))
                    .font(.system(size: 52, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))

            HStack(spacing: 10) {
                if store.timerRunning {
                    Button {
                        store.timerPause()
                    } label: {
                        Label("一時停止", systemImage: "pause.fill")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button {
                        store.timerStart()
                    } label: {
                        Label(store.timerElapsed(now: Date()) > 0 ? "再開" : "勉強を始める",
                              systemImage: "play.fill")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .primaryButton()
                }
                Button(role: .destructive) {
                    store.timerReset()
                } label: {
                    Label("リセット", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .disabled(store.timerElapsed(now: Date()) == 0)
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

            Button {
                if let result = store.timerFinish(subject: store.timerSubject) {
                    recorded = result
                }
            } label: {
                Label("勉強を終えて記録する", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .primaryButton()
            .disabled(store.timerElapsed(now: Date()) < 60)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 12, trailing: 16))

            Text("1分以上計ると記録できます。タイマーは他のタブに移っても進み続けます（アプリを終了するとリセットされます）。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 手入力

    private var manualSection: some View {
        Section("時間を選んで記録") {
            subjectChips(selection: $manualSubject)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

            HStack {
                Text("勉強時間")
                    .fontWeight(.semibold)
                Spacer()
                Text(SFmt.minutes(manualMinutes))
                    .font(.title3)
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }
            Stepper("5分単位で調整", value: $manualMinutes, in: 5...600, step: 5)
                .font(.subheadline)
                .frame(minHeight: 44)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([15, 30, 45, 60, 90, 120], id: \.self) { m in
                        Button("\(m)分") {
                            manualMinutes = m
                        }
                        .buttonStyle(.bordered)
                        .tint(manualMinutes == m ? Theme.accent : .gray)
                        .frame(minHeight: 44)
                    }
                }
                .padding(.vertical, 2)
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

            DatePicker("日付", selection: $manualDate, in: ...Date(), displayedComponents: .date)
                .frame(minHeight: 44)

            Button {
                recorded = store.addRecord(minutes: manualMinutes, subject: manualSubject, date: manualDate)
            } label: {
                Label("この内容で記録する", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .primaryButton()
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 12, trailing: 16))
        }
    }

    // MARK: - 履歴

    private var sortedRecords: [StudyRecord] {
        store.state.records.sorted { $0.date > $1.date }
    }

    private var historySection: some View {
        Section("最近の記録") {
            if sortedRecords.isEmpty {
                Text("まだ記録がありません。上のタイマーか手入力で、最初の勉強時間を記録してください。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(sortedRecords.prefix(50))) { record in
                    RecordRowView(record: record)
                }
                .onDelete { offsets in
                    let visible = Array(sortedRecords.prefix(50))
                    for idx in offsets {
                        store.deleteRecord(visible[idx])
                    }
                }
            }
        }
    }
}

/// 履歴の1行
struct RecordRowView: View {
    var record: StudyRecord

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Subjects.color(record.subject))
                .frame(width: 10, height: 10)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(record.subject)
                    .fontWeight(.semibold)
                Text(dateLabel(record.date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(SFmt.minutes(record.minutes))
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .frame(minHeight: 44)
        .padding(.vertical, 2)
    }

    private func dateLabel(_ d: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(d) { return "今日" }
        if cal.isDateInYesterday(d) { return "昨日" }
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return "\(c.year ?? 0)/\(c.month ?? 0)/\(c.day ?? 0)"
    }
}

/// 記録完了のシート
struct RecordSheet: View {
    var result: RecordResult
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: Theme.spaceM) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            Text("記録しました")
                .font(.title.weight(.semibold))
            Text("\(result.subject)を\(SFmt.minutes(result.minutes))勉強しました。")
                .foregroundStyle(.secondary)

            VStack(spacing: Theme.spaceS) {
                sheetRow(title: "今日の合計", value: SFmt.minutes(result.todayMinutes))
                sheetRow(title: "連続", value: "\(result.streakDays)日")
            }
            .padding(Theme.spaceM)
            .background(Theme.cardBackground,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            )
            .padding(.horizontal)

            Button {
                dismiss()
            } label: {
                Text("閉じる")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .primaryButton()
            .padding(.horizontal)
            Spacer()
        }
        .background(Theme.pageBackground)
        .presentationDetents([.medium])
    }

    private func sheetRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .monospacedDigit()
        }
    }
}
