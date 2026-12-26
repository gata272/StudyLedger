import SwiftUI
import UIKit

/// 長文マイニングのテーマ。
/// 紙色の背景、墨色の文字、強い色は青色1色のみ。余白は 8 / 16 / 24。
enum Theme {
    static let accent = Color(red: 0.130, green: 0.380, blue: 0.780) // 青
    /// 正誤だけに使う意味色。アクセント（青）とは分け、不正解は赤で示す。
    static let correct = Color(red: 0.145, green: 0.478, blue: 0.290)
    static let incorrect = Color(red: 0.780, green: 0.243, blue: 0.114)
    /// 失敗・破壊的操作の意味色（不正解と同一の赤）。
    static let danger = incorrect
    static let star = Color(red: 0.780, green: 0.553, blue: 0.102)
    static let radius: CGFloat = 16
    static let radiusS: CGFloat = 12
    static let spring = Animation.spring(response: 0.35, dampingFraction: 1.0)

    static let spaceS: CGFloat = 8
    static let spaceM: CGFloat = 16
    static let spaceL: CGFloat = 24

    /// 紙色（ライト）/ 墨に近い暗色（ダーク）
    static let pageBackground = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.086, green: 0.078, blue: 0.059, alpha: 1)
            : UIColor(red: 0.980, green: 0.973, blue: 0.957, alpha: 1)
    })
    static let cardBackground = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.125, green: 0.114, blue: 0.090, alpha: 1)
            : UIColor.white
    })
    static let line = Color.primary.opacity(0.10)
}

/// 影を使わず、細い境界線だけで区切る面。
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(Theme.spaceM)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.line, lineWidth: 1)
            )
    }
}

struct SectionLabel: View {
    let title: String
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.subheadline.weight(.semibold))
            Spacer()
            if let detail {
                Text(detail).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
        }
    }
}

/// 主ボタン。iOS 26では本物のLiquid Glass（glassProminent）、
/// それ以前は従来のborderedProminent。ガラスは浮遊する操作部品にだけ使う。
struct PrimaryButtonModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.buttonStyle(.glassProminent).tint(Theme.accent)
        } else {
            content.buttonStyle(.borderedProminent).tint(Theme.accent)
        }
    }
}

extension View {
    func primaryButton() -> some View {
        modifier(PrimaryButtonModifier())
    }
}

/// 押した瞬間に少し縮むボタン。タップの手応えを即時に返す（apple_design_feel）。
struct PressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(reduceMotion ? nil : Theme.spring, value: configuration.isPressed)
    }
}

extension View {
    func pressable() -> some View { buttonStyle(PressableButtonStyle()) }
}


// MARK: - 共通部品

extension View {
    /// 一覧・フォームの地を紙色にそろえる。行は白い面のまま残し、影は使わない。
    func ledgerBackground() -> some View {
        scrollContentBackground(.hidden).background(Theme.pageBackground)
    }
    /// 静かな面（カード）。細い境界線だけで区切る。
    func ledgerSurface(radius: CGFloat = Theme.radius) -> some View {
        background(Theme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Theme.line, lineWidth: 1))
    }
}

/// 進捗の細い線。割合だけを示し、装飾はしない。
struct ProgressTrack: View {
    var fraction: Double
    var tint: Color = Theme.accent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.08))
                Capsule().fill(tint)
                    .frame(width: geo.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: 4)
        .animation(reduceMotion ? nil : Theme.spring, value: fraction)
        .accessibilityHidden(true)
    }
}

/// 成績の値（+n / -n）。正は緑、負は赤、0は控えめに。
struct ScoreMark: View {
    let score: Int
    var body: some View {
        Text(score > 0 ? "+\(score)" : "\(score)")
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(score > 0 ? Theme.correct
                             : score < 0 ? Theme.incorrect : Color.secondary)
    }
}

/// 読み込み中の表示。素材はこの浮遊面だけに使う。
struct LoadingOverlay: View {
    let text: String
    var body: some View {
        ZStack {
            Color.black.opacity(0.18).ignoresSafeArea()
            VStack(spacing: Theme.spaceS) {
                ProgressView().tint(Theme.accent)
                Text(text).font(.callout)
            }
            .padding(Theme.spaceL)
            .background(.regularMaterial,
                        in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
        }
        .accessibilityElement(children: .combine)
    }
}


/// 完了・失敗の知らせ。alertで操作を止めず、画面下のバナーで示して閉じられる。
struct NoticeBanner: View {
    let title: String
    var message: String = ""
    var systemImage: String = "checkmark.circle.fill"
    var tint: Color = Theme.accent
    var onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Theme.spaceS) {
            Image(systemName: systemImage)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                if !message.isEmpty {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: Theme.spaceS)
            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("知らせを閉じる")
        }
        .padding(.leading, Theme.spaceM)
        .padding(.vertical, Theme.spaceS)
        .background(.regularMaterial,
                    in: RoundedRectangle(cornerRadius: Theme.radius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
            .strokeBorder(Theme.line, lineWidth: 1))
        .padding(.horizontal, Theme.spaceM)
        .padding(.bottom, Theme.spaceS)
        .accessibilityElement(children: .contain)
    }
}
