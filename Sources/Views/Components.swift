import SafariServices
import SwiftUI
import UIKit

// MARK: - Cards & headings

/// 一张圆角设置卡片：小标题 + 可选的右侧说明 + 内容。
struct SectionCard<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var trailing: String? = nil
    private let content: Content

    init(title: String, subtitle: String? = nil, trailing: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.1)
                    .foregroundStyle(Theme.faint)
                Spacer(minLength: 4)
                if let trailing {
                    Text(trailing)
                        .font(Theme.mono(11, weight: .semibold))
                        .foregroundStyle(Theme.faint)
                }
            }
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.faint)
                    .fixedSize(horizontal: false, vertical: true)
            }
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}

/// 小标题：等宽小字，像收音机面板上的刻度。
struct PanelTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .tracking(1.1)
            .foregroundStyle(Theme.faint)
            .padding(.top, 16)
            .padding(.bottom, 6)
    }
}

struct NoteText: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11.5))
            .foregroundStyle(Theme.faint)
            .fixedSize(horizontal: false, vertical: true)
            .lineSpacing(2)
    }
}

struct SheetHeader: View {
    let title: String
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
            Spacer(minLength: 8)
            Button {
                onClose()
                Haptics.tap()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.dim)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Theme.card3))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("Close"))
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

// MARK: - Small pieces

/// 当前电台卡片上的小标签。
struct TagChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .tracking(0.3)
            .foregroundStyle(Theme.dim)
            .padding(.horizontal, 9)
            .padding(.vertical, 3)
            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
    }
}

/// 「直播」标签：一个小橙点轻轻呼吸。
struct LiveTag: View {
    @State private var dim = false

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(Theme.accent)
                .frame(width: 5, height: 5)
                .opacity(dim ? 0.25 : 1)
                .animation(.easeInOut(duration: 1).repeatForever(autoreverses: true), value: dim)
            Text("LIVE")
                .font(.system(size: 12, weight: .medium))
                .tracking(0.4)
        }
        .foregroundStyle(Theme.accent)
        .padding(.horizontal, 9)
        .padding(.vertical, 3)
        .overlay(Capsule().stroke(Theme.accentLine, lineWidth: 1))
        .onAppear { dim = true }
    }
}

struct ProBadge: View {
    var body: some View {
        Text("PRO")
            .font(.system(size: 10, weight: .bold))
            .tracking(0.6)
            .foregroundStyle(Theme.accentOn)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 6).fill(Theme.accentGradient))
    }
}

/// 设置面板里的一行：图标、标题、副标题、右侧数值与箭头。
struct SettingsRow: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    var value: String? = nil
    var arrow: Bool = false
    var tint: Color? = nil
    var badge: String? = nil
    var action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(tint ?? Theme.dim)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12.5))
                            .foregroundStyle(Theme.faint)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 6)
                if let badge {
                    ProBadge()
                }
                if let value {
                    Text(value)
                        .font(.system(size: 13.5))
                        .foregroundStyle(Theme.dim)
                        .lineLimit(1)
                }
                if arrow {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.faint)
                }
            }
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 细分隔线，放在列表两行之间。
struct Hairline: View {
    var body: some View {
        Rectangle()
            .fill(Theme.line)
            .frame(height: 1)
    }
}

// MARK: - Toast

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
}

struct ToastView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12.5, weight: .medium))
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(Capsule().fill(Theme.card2))
            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
            .padding(.horizontal, 24)
    }
}

// MARK: - System sheets

struct ShareItems: Identifiable {
    let id = UUID()
    let items: [Any]
}

/// 系统分享面板：发微信、存相册、发 X 都由用户自己选。
struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct SafariTarget: Identifiable {
    let id = UUID()
    let url: URL
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let configuration = SFSafariViewController.Configuration()
        configuration.entersReaderIfAvailable = false
        configuration.barCollapsingEnabled = true
        let controller = SFSafariViewController(url: url, configuration: configuration)
        controller.preferredControlTintColor = UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? "F2B45F" : "B3522A")
        }
        controller.dismissButtonStyle = .close
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
