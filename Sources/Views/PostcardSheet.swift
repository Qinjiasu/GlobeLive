import SwiftUI

/// 明信片面板：预览、保存/分享、以及免费版到 Pro 的升级入口。
/// 分享永远是自愿的，不会解锁任何功能。
struct PostcardSheet: View {
    let selection: NowPlayingSource
    let onUpgrade: () -> Void

    @EnvironmentObject private var store: StoreManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @State private var image: UIImage?
    @State private var shareItems: ShareItems?

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: L10n.t("Postcard")) { dismiss() }

            ScrollView {
                VStack(spacing: 12) {
                    preview
                    Text(store.isPro
                         ? L10n.t("Pro: 1080×1350 · no watermark")
                         : L10n.t("Free: 720×900 · @Qgg1688 watermark"))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.faint)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        guard let image else { return }
                        Haptics.tap()
                        shareItems = ShareItems(items: [image])
                    } label: {
                        Text(store.isPro
                             ? L10n.t("Save & share postcard · 1080×1350")
                             : L10n.t("Save & share postcard · 720×900"))
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundStyle(Theme.accentOn)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.accentGradient))
                            .shadow(color: Theme.glow, radius: 12, y: 6)
                    }
                    .buttonStyle(.plain)
                    .disabled(image == nil)

                    NoteText(text: L10n.t("Save it, then post it anywhere."))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    NoteText(text: L10n.t("Sharing is voluntary — it never unlocks features."))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if !store.isPro {
                        Button {
                            Haptics.tap()
                            onUpgrade()
                        } label: {
                            Text(L10n.t("HD postcard, no watermark — 1080×1350"))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.dim)
                                .frame(maxWidth: .infinity)
                                .frame(height: 46)
                                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
        }
        .background(Theme.sheet.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear { render() }
        .onChange(of: store.isPro) { _, _ in render() }
        .sheet(item: $shareItems) { payload in
            ActivityShareSheet(items: payload.items)
                .appAppearance()
        }
    }

    @ViewBuilder
    private var preview: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(4.0 / 5.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
        } else {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.card3)
                .aspectRatio(4.0 / 5.0, contentMode: .fit)
                .overlay(ProgressView())
        }
    }

    private func render() {
        image = PostcardRenderer.makeCard(selection: selection, isPro: store.isPro, isNight: colorScheme == .dark)
    }
}
