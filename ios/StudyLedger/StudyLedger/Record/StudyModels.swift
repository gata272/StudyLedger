import Foundation
import SwiftUI

// MARK: - 科目

enum Subjects {
    static let all = ["国語", "数学ⅠA", "数学ⅡB", "数学ⅢC", "英語", "化学", "物理", "社会", "その他"]

    static func color(_ subject: String) -> Color {
        switch subject {
        case "国語": return .pink
        case "数学ⅠA": return .blue
        case "数学ⅡB": return .teal
        case "数学ⅢC": return .indigo
        case "英語": return .orange
        case "化学": return .green
        case "物理": return .cyan
        case "社会": return .brown
        default: return .gray
        }
    }
}

// MARK: - 勉強記録

struct StudyRecord: Identifiable, Codable {
    var id: UUID
    var date: Date
    var minutes: Int
    var subject: String
    /// 旧スタディガチャ形式の名残。読み込み互換のために残すだけで、表示・加算はしない
    var coinsEarned: Int? = nil
}

// MARK: - 保存される記録状態

/// 勉強記録だけを保持する。旧形式（studygacha-state.json）の
/// コイン・ガチャ回数・コレクションは読み捨てる。
struct StudyState: Codable {
    var totalMinutes: Int = 0
    var records: [StudyRecord] = []

    private enum CodingKeys: String, CodingKey {
        case totalMinutes
        case records
    }

    init(totalMinutes: Int = 0, records: [StudyRecord] = []) {
        self.totalMinutes = totalMinutes
        self.records = records
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        records = try container.decodeIfPresent([StudyRecord].self, forKey: .records) ?? []
        totalMinutes = try container.decodeIfPresent(Int.self, forKey: .totalMinutes)
            ?? records.reduce(0) { $0 + $1.minutes }
    }
}

// MARK: - 記録完了の結果

struct RecordResult: Identifiable {
    var id = UUID()
    var minutes: Int
    var subject: String
    var todayMinutes: Int
    var streakDays: Int
}

// MARK: - 表示用フォーマット

enum SFmt {
    static func minutes(_ m: Int) -> String {
        if m >= 60 {
            let h = m / 60, rest = m % 60
            return rest > 0 ? "\(h)時間\(rest)分" : "\(h)時間"
        }
        return "\(m)分"
    }

    static func clock(seconds: Int) -> String {
        let h = seconds / 3600, m = (seconds % 3600) / 60, s = seconds % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    static func dateShort(_ d: Date) -> String {
        let c = Calendar.current.dateComponents([.month, .day], from: d)
        return "\(c.month ?? 0)/\(c.day ?? 0)"
    }

    static let weekdayNames = ["日", "月", "火", "水", "木", "金", "土"]
}
