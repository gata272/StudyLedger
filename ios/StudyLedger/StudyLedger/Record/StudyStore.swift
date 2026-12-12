import Foundation
import SwiftUI

/// 勉強記録の状態とロジック（タイマー、記録、集計）
@MainActor
final class StudyStore: ObservableObject {
    @Published var state = StudyState()

    // タイマー（セッション内のみ保持）
    @Published var timerRunning = false
    @Published var timerSubject = "数学ⅠA"
    private var timerStartDate: Date?
    private var timerBaseSeconds = 0

    init() {
        load()
    }

    // MARK: - 保存

    private var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private var saveURL: URL {
        documentsURL.appendingPathComponent("study-records.json")
    }

    /// 旧スタディガチャ形式。記録だけを引き継ぐために初回だけ読む（書き換え・削除はしない）
    private var legacySaveURL: URL {
        documentsURL.appendingPathComponent("studygacha-state.json")
    }

    private func load() {
        if let data = try? Data(contentsOf: saveURL),
           let decoded = try? JSONDecoder().decode(StudyState.self, from: data) {
            state = decoded
            return
        }
        if let data = try? Data(contentsOf: legacySaveURL),
           let decoded = try? JSONDecoder().decode(StudyState.self, from: data) {
            state = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: saveURL, options: .atomic)
        }
    }

    // MARK: - 集計

    func minutes(on day: Date) -> Int {
        let cal = Calendar.current
        return state.records
            .filter { cal.isDate($0.date, inSameDayAs: day) }
            .reduce(0) { $0 + $1.minutes }
    }

    var todayMinutes: Int { minutes(on: Date()) }

    /// 連続勉強日数（今日、なければ昨日から遡る）
    var currentStreak: Int {
        let cal = Calendar.current
        let days = Set(state.records.map { cal.startOfDay(for: $0.date) })
        var streak = 0
        var day = cal.startOfDay(for: Date())
        if !days.contains(day) {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        while days.contains(day) {
            streak += 1
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return streak
    }

    /// 直近7日分（古い順）: (日付, 分)
    var last7Days: [(date: Date, minutes: Int)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).reversed().map { offset in
            let d = cal.date(byAdding: .day, value: -offset, to: today) ?? today
            return (date: d, minutes: minutes(on: d))
        }
    }

    /// 科目別の累計分（多い順）
    var subjectTotals: [(subject: String, minutes: Int)] {
        var map: [String: Int] = [:]
        for r in state.records { map[r.subject, default: 0] += r.minutes }
        return map.map { (subject: $0.key, minutes: $0.value) }
            .sorted { $0.minutes > $1.minutes }
    }

    // MARK: - 記録

    /// 勉強を記録する。記録後の今日の合計と連続日数を返す
    @discardableResult
    func addRecord(minutes: Int, subject: String, date: Date) -> RecordResult {
        let record = StudyRecord(id: UUID(), date: date, minutes: minutes, subject: subject)
        state.records.append(record)
        state.totalMinutes += minutes
        save()
        return RecordResult(minutes: minutes, subject: subject,
                            todayMinutes: todayMinutes, streakDays: currentStreak)
    }

    func deleteRecord(_ record: StudyRecord) {
        state.records.removeAll { $0.id == record.id }
        state.totalMinutes = max(0, state.totalMinutes - record.minutes)
        save()
    }

    // MARK: - タイマー

    func timerElapsed(now: Date) -> Int {
        var sec = timerBaseSeconds
        if timerRunning, let start = timerStartDate {
            sec += max(0, Int(now.timeIntervalSince(start)))
        }
        return sec
    }

    func timerStart() {
        guard !timerRunning else { return }
        timerStartDate = Date()
        timerRunning = true
    }

    func timerPause() {
        guard timerRunning, let start = timerStartDate else { return }
        timerBaseSeconds += max(0, Int(Date().timeIntervalSince(start)))
        timerStartDate = nil
        timerRunning = false
    }

    func timerReset() {
        timerStartDate = nil
        timerBaseSeconds = 0
        timerRunning = false
    }

    /// タイマーを止めて、その分数を記録する（1分未満はnil）
    func timerFinish(subject: String) -> RecordResult? {
        let seconds = timerElapsed(now: Date())
        let minutes = seconds / 60
        guard minutes >= 1 else { return nil }
        timerReset()
        return addRecord(minutes: minutes, subject: subject, date: Date())
    }
}
