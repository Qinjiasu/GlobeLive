import SwiftUI

/// 为什么弹出付费墙：在收藏满 3 个、点睡眠定时或明信片升级时给出对应的说明。
enum ProReason {
    case general
    case favorites
    case sleep
    case postcard

    var message: String {
        switch self {
        case .general:
            return L10n.t("Unlock unlimited favorites, the sleep timer and HD postcards.")
        case .favorites:
            return L10n.t("The free plan keeps 3 saved cities. Pro keeps them all.")
        case .sleep:
            return L10n.t("Fall asleep to a city and let GlobeLive stop itself.")
        case .postcard:
            return L10n.t("Export a 1080×1350 postcard with no watermark.")
        }
    }
}

/// 碰到免费额度或 Pro 功能时弹出来的付费墙。
struct ProPaywallView: View {
    let reason: ProReason

    @EnvironmentObject private var store: StoreManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: L10n.t("GlobeLive Pro")) { dismiss() }

            ScrollView {
                VStack(spacing: 16) {
                    heroCard
                    featureCard
                    Text(reason.message)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)

                    if let error = store.errorMessage {
                        Text(error)
                            .font(.system(size: 12))
                            .foregroundStyle(Color(hex: "EE857A"))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }

                    VStack(spacing: 10) {
                        Button {
                            Task {
                                let success = await store.purchasePro()
                                if success {
                                    Haptics.success()
                                    dismiss()
                                }
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if store.isPurchasing {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .tint(Color(hex: "241D14"))
                                } else {
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 14, weight: .bold))
                                    Text(store.isPro ? L10n.t("Pro unlocked") : L10n.f("Unlock Pro for %@", store.displayPrice))
                                        .font(.system(size: 16, weight: .heavy))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .foregroundStyle(Color(hex: "241D14"))
                            .background(RoundedRectangle(cornerRadius: 15).fill(Theme.goldGradient))
                            .shadow(color: Theme.glow, radius: 14, y: 6)
                        }
                        .buttonStyle(.plain)
                        .disabled(store.isPurchasing || store.isPro)

                        HStack(spacing: 22) {
                            Button(L10n.t("Restore purchase")) {
                                Task {
                                    await store.restorePurchases()
                                    if store.isPro {
                                        Haptics.success()
                                        dismiss()
                                    }
                                }
                            }
                            Button(L10n.t("Maybe later")) { dismiss() }
                        }
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.dim)
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)

                    Text(L10n.t("One-time purchase, no subscription, family sharing supported. Billed through the App Store."))
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.faint)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 12)
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
            }
        }
        .background(Theme.sheet.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear { store.clearError() }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("GLOBELIVE PRO")
                .font(Theme.mono(10.5, weight: .semibold))
                .tracking(2)
                .foregroundStyle(Theme.proGold.opacity(0.85))

            VStack(alignment: .leading, spacing: 4) {
                Text(store.isPro ? L10n.t("Pro unlocked") : L10n.f("%@ · lifetime", store.displayPrice))
                    .font(Theme.display(26, weight: .bold))
                    .foregroundStyle(Theme.proText)
                Text(L10n.t("Lifetime · pay once, keep forever"))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.proText.opacity(0.75))
            }

            VStack(alignment: .leading, spacing: 7) {
                proLine(L10n.t("Unlimited favorites — keep the whole map"))
                proLine(L10n.t("Sleep timer — stops itself after 15 / 30 / 60 min"))
                proLine(L10n.t("HD postcard, no watermark — 1080×1350"))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.proGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.proGold.opacity(0.3), lineWidth: 1)
        )
    }

    private func proLine(_ text: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "checkmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Theme.proGold)
            Text(text)
                .font(.system(size: 13.5))
                .foregroundStyle(Theme.proText.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var featureCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            featureRow(icon: "heart.fill",
                       title: L10n.t("Unlimited favorites"),
                       detail: L10n.t("The free plan keeps 3 saved cities. Pro keeps every city you love."))
            featureRow(icon: "moon.zzz.fill",
                       title: L10n.t("Sleep timer"),
                       detail: L10n.t("15, 30 or 60 minutes — playback stops on its own."))
            featureRow(icon: "photo.on.rectangle.angled",
                       title: L10n.t("HD postcard"),
                       detail: L10n.t("1080×1350, no watermark, ready for X or anywhere else."))
            featureRow(icon: "infinity",
                       title: L10n.t("Free core stays free"),
                       detail: L10n.t("The 3D globe, every station and live view, and random roaming are always free."))
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
