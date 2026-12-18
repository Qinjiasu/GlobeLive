import StoreKit
import SwiftUI
import UIKit

/// 设置面板：Pro、收藏、睡眠定时、外观、语言、反馈邮件、去评分、𝕏 与关于。
struct SettingsSheet: View {
    let onPickStation: (Station) -> Void

    @EnvironmentObject private var player: RadioPlayer
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var appearance: AppearanceStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview

    @State private var showPaywall = false
    @State private var paywallReason: ProReason = .general
    @State private var showSleepPicker = false
    @State private var safariTarget: SafariTarget?
    @State private var shareItems: ShareItems?

    private var isPro: Bool { store.isPro }

    private var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    private var favoriteStations: [Station] {
        favorites.ids.compactMap { StationCatalog.station($0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: L10n.t("Settings")) { dismiss() }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    favoritesCard
                    proCard
                    appearanceCard
                    contactCard
                    aboutCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
        }
        .background(Theme.sheet.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showPaywall) {
            ProPaywallView(reason: paywallReason)
                .appAppearance()
        }
        .sheet(item: $safariTarget) { target in
            SafariView(url: target.url)
                .ignoresSafeArea()
                .appAppearance()
        }
        .sheet(item: $shareItems) { payload in
            ActivityShareSheet(items: payload.items)
                .appAppearance()
        }
        .confirmationDialog(L10n.t("Sleep timer"), isPresented: $showSleepPicker, titleVisibility: .visible) {
            Button(L10n.t("15 min")) { chooseSleep(15) }
            Button(L10n.t("30 min")) { chooseSleep(30) }
            Button(L10n.t("60 min")) { chooseSleep(60) }
            Button(L10n.t("Off"), role: .destructive) { chooseSleep(nil) }
            Button(L10n.t("Cancel"), role: .cancel) {}
        } message: {
            Text(L10n.t("Playback stops on its own when the timer runs out."))
        }
    }

    // MARK: - Favorites

    private var favoritesCard: some View {
        SectionCard(title: L10n.t("Favorites"),
                    trailing: isPro ? "\(favorites.ids.count)" : "\(favorites.ids.count)/\(FavoritesStore.freeLimit)") {
            if favoriteStations.isEmpty {
                Text(L10n.t("Nothing saved yet. Tap ♥ on a city you like."))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.faint)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 0) {
                    ForEach(favoriteStations) { station in
                        HStack(spacing: 8) {
                            Button {
                                Haptics.tap()
                                onPickStation(station)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(station.cityName)
                                        .font(.system(size: 16.5))
                                        .foregroundStyle(Theme.ink)
                                    Text("\(station.name) · \(station.genreName)")
                                        .font(.system(size: 13))
                                        .foregroundStyle(Theme.faint)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                favorites.remove(station.id)
                                Haptics.tap()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.faint)
                                    .frame(width: 34, height: 34)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L10n.t("Remove"))
                        }
                        .padding(.vertical, 4)
                        if station.id != favoriteStations.last?.id {
                            Hairline()
                        }
                    }
                }
            }
            if !isPro {
                NoteText(text: L10n.t("Free plan keeps 3 saved cities · PRO → ∞"))
            }
        }
    }

    // MARK: - Pro & preferences

    private var proCard: some View {
        VStack(spacing: 0) {
            SettingsRow(icon: "crown.fill",
                        title: "GlobeLive Pro",
                        subtitle: isPro ? L10n.t("Pro unlocked") : L10n.t("Lifetime · pay once, keep forever"),
                        value: isPro ? nil : "\(store.displayPrice) →",
                        tint: Theme.proGold,
                        badge: isPro ? "PRO" : nil) {
                if !isPro {
                    paywallReason = .general
                    showPaywall = true
                }
            }
            Hairline()
            SettingsRow(icon: "timer",
                        title: L10n.t("Sleep timer"),
                        subtitle: isPro ? L10n.t("15 / 30 / 60 min") : L10n.t("Pro feature"),
                        value: sleepValue,
                        tint: player.sleepEnd != nil ? Theme.accent : nil) {
                if !isPro {
                    paywallReason = .sleep
                    showPaywall = true
                } else {
                    showSleepPicker = true
                }
            }
            Hairline()
            SettingsRow(icon: "globe",
                        title: L10n.t("Language"),
                        subtitle: L10n.t("Follows the system. Switch in iOS Settings → GlobeLive → Language."),
                        value: L10n.isChinese ? "中文" : "English") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        }
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    private var sleepValue: String {
        if player.sleepEnd != nil, let minutes = player.sleepMinutesRemaining {
            return "\(minutes) \(L10n.t("min"))"
        }
        return L10n.t("Off")
    }

    // MARK: - Appearance

    private var appearanceCard: some View {
        SectionCard(title: L10n.t("Appearance")) {
            AppearancePicker()
        }
    }

    // MARK: - Contact & support

    private var contactCard: some View {
        VStack(spacing: 0) {
            SettingsRow(icon: "envelope",
                        title: L10n.t("Feedback"),
                        subtitle: L10n.f("Write to %@", AppLinks.mail),
                        arrow: true) {
                if let url = AppLinks.mailto {
                    openURL(url)
                }
            }
            Hairline()
            SettingsRow(icon: "star.fill",
                        title: L10n.t("Rate us"),
                        subtitle: L10n.t("A five-star helps a lot."),
                        tint: Theme.accent) {
                Haptics.tap()
                requestReview()
            }
            Hairline()
            SettingsRow(icon: "square.and.arrow.up",
                        title: L10n.t("Recommend to a friend"),
                        subtitle: L10n.t("Share GlobeLive with someone — always voluntary.")) {
                Haptics.tap()
                shareItems = ShareItems(items: [Invite.message])
            }
            Hairline()
            SettingsRow(icon: "at",
                        title: "𝕏 @Qgg1688",
                        subtitle: L10n.t("The maker, daily."),
                        arrow: true) {
                if let url = AppLinks.xURL {
                    openURL(url)
                }
            }
            Hairline()
            SettingsRow(icon: "hand.raised",
                        title: L10n.t("Privacy policy"),
                        arrow: true) {
                if let url = AppLinks.privacyURL {
                    safariTarget = SafariTarget(url: url)
                }
            }
            Hairline()
            SettingsRow(icon: "questionmark.circle",
                        title: L10n.t("Technical support"),
                        arrow: true) {
                if let url = AppLinks.supportURL {
                    safariTarget = SafariTarget(url: url)
                }
            }
        }
        .padding(.horizontal, 14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    // MARK: - About

    private var aboutCard: some View {
        SectionCard(title: L10n.t("About")) {
            VStack(alignment: .leading, spacing: 9) {
                Text(L10n.t("Sources: Radio Browser · NASA GIBS · NYC DOT · foto-webcam.eu"))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.t("Radio streams play directly from each public station; satellite and camera images come from public sources. No account, no tracking."))
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.faint)
                    .fixedSize(horizontal: false, vertical: true)
                Hairline()
                HStack {
                    Text("GlobeLive")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Theme.dim)
                    Spacer()
                    Text(version)
                        .font(Theme.mono(12, weight: .medium))
                        .foregroundStyle(Theme.faint)
                }
            }
        }
    }

    // MARK: - Actions

    private func chooseSleep(_ minutes: Int?) {
        player.setSleep(minutes: minutes)
        Haptics.tap()
    }
}
