import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var player: RadioPlayer
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var store: StoreManager
    @EnvironmentObject private var appearance: AppearanceStore
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL

    @State private var selection: NowPlayingSource
    @State private var fly: FlyCommand?
    @State private var hintVisible = true
    @State private var toast: ToastMessage?
    @State private var showExplore = false
    @State private var showSettings = false
    @State private var showPro = false
    @State private var paywallReason: ProReason = .general
    @State private var showShare = false
    @State private var liveTarget: LiveTarget?
    @State private var showSleepPicker = false
    @State private var clockTick = Date()

    private let clockTimer = Timer.publish(every: 10, on: .main, in: .common).autoconnect()

    init() {
        let lastID = UserDefaults.standard.string(forKey: "globelive.last") ?? ""
        let station = StationCatalog.station(lastID)
            ?? StationCatalog.station("fip")
            ?? StationCatalog.stations[0]
        _selection = State(initialValue: .station(station))
    }

    private var isNight: Bool { colorScheme == .dark }

    private var favOn: Bool {
        guard let id = selection.stationID else { return false }
        return favorites.isFavorite(id)
    }

    var body: some View {
        ZStack {
            background

            GlobeCanvas(stations: StationCatalog.stations,
                        selectedID: selection.stationID,
                        isNight: isNight,
                        isChinese: L10n.isChinese,
                        isPulsing: player.isPlaying,
                        fly: fly,
                        onSelect: { station in
                            select(station, playNow: true, hideHint: true)
                        })
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                if hintVisible {
                    hintButton
                }
                Spacer(minLength: 0)
                explorePill
                nowCard
            }

            if let toast {
                VStack {
                    ToastView(text: toast.text)
                        .padding(.top, 54)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    Spacer(minLength: 0)
                }
                .allowsHitTesting(false)
            }
        }
        .background(Theme.bg0.ignoresSafeArea())
        .onReceive(clockTimer) { _ in clockTick = Date() }
        .onAppear {
            if let id = selection.stationID {
                UserDefaults.standard.set(id, forKey: "globelive.last")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 7) {
                withAnimation(.easeOut(duration: 0.6)) { hintVisible = false }
            }
        }
        .onChange(of: player.failureTick) { _, _ in
            showToast(L10n.t("Can't reach this station — try another city"))
        }
        .onChange(of: player.sleepEndedTick) { _, _ in
            showToast(L10n.t("Sleep timer ended — playback stopped"))
        }
        .onChange(of: store.isPro) { _, newValue in
            if newValue {
                Haptics.success()
                showToast(L10n.t("Pro unlocked"))
            }
        }
        .sheet(isPresented: $showExplore) {
            ExploreSheet(selection: selection,
                         onPickStation: { station in
                             showExplore = false
                             select(station, playNow: true, hideHint: true)
                         },
                         onPickTop: { top in
                             selectTop(top)
                         },
                         onPickCamera: { cam in
                             openCamera(cam)
                         })
                .appAppearance()
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet(onPickStation: { station in
                showSettings = false
                select(station, playNow: true, hideHint: true)
            })
            .appAppearance()
        }
        .sheet(isPresented: $showPro) {
            ProPaywallView(reason: paywallReason)
                .appAppearance()
        }
        .sheet(item: $liveTarget) { target in
            LiveSheet(target: target)
                .appAppearance()
        }
        .sheet(isPresented: $showShare) {
            PostcardSheet(selection: selection, onUpgrade: {
                showShare = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    paywallReason = .postcard
                    showPro = true
                }
            })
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

    // MARK: - Background

    private var background: some View {
        RadialGradient(colors: [Theme.bg1, Theme.bg0],
                       center: UnitPoint(x: 0.5, y: 0.08),
                       startRadius: 4,
                       endRadius: 560)
            .ignoresSafeArea()
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 6) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    brandTitle
                    tagline
                }
                brandTitle
            }
            Spacer(minLength: 4)
            xPill
            ThemeToggleButton(size: 36)
            Button {
                Haptics.tap()
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Theme.dim)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Theme.card.opacity(0.55)))
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.t("Settings"))
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    private var brandTitle: some View {
        Text("GlobeLive")
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(Theme.ink)
    }

    private var tagline: some View {
        Text(L10n.t("the world, now"))
            .font(.system(size: 11))
            .foregroundStyle(Theme.faint)
            .lineLimit(1)
    }

    private var xPill: some View {
        Button {
            if let url = AppLinks.xURL { openURL(url) }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "at")
                    .font(.system(size: 12, weight: .bold))
                Text("@Qgg1688")
                    .font(.system(size: 12.5, weight: .medium))
            }
            .foregroundStyle(Theme.dim)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background(Capsule().fill(Theme.card.opacity(0.55)))
            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.t("Follow @Qgg1688 on X"))
    }

    private var hintButton: some View {
        Button {
            hideHint()
            showExplore = true
        } label: {
            Text(L10n.t("Drag the globe · tap a city"))
                .font(.system(size: 13))
                .tracking(0.3)
                .foregroundStyle(Theme.faint)
                .padding(.vertical, 4)
                .padding(.horizontal, 10)
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }

    // MARK: - Explore pill

    private var explorePill: some View {
        Button {
            Haptics.tap()
            showExplore = true
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                Text(L10n.t("Explore cities"))
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundStyle(Theme.dim)
            .padding(.horizontal, 16)
            .frame(height: 40)
            .background(Capsule().fill(Theme.card))
            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .padding(.bottom, 8)
    }

    // MARK: - Now card

    private var nowCard: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(selection.title)
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        Text(selection.subtitle)
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.faint)
                            .lineLimit(1)
                    }
                    HStack(spacing: 8) {
                        Text(selection.line)
                            .font(.system(size: 15))
                            .foregroundStyle(Theme.ink.opacity(0.92))
                            .lineLimit(1)
                        if let station = selection.station {
                            Text("\(Clock.localTime(timeZoneID: station.tz, date: clockTick)) \(L10n.t("local"))")
                                .font(Theme.mono(14))
                                .foregroundStyle(Theme.dim)
                                .lineLimit(1)
                        }
                    }
                    .padding(.top, 6)

                    tagsRow
                        .padding(.top, 8)
                }
                Spacer(minLength: 0)
                playButton
            }
            .padding(.top, 14)
            .padding(.horizontal, 15)

            controlsRow
        }
        .background(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .fill(Theme.card)
                .shadow(color: .black.opacity(isNight ? 0.50 : 0.16), radius: 22, y: 10)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private var tagsRow: some View {
        HStack(spacing: 6) {
            if let genre = selection.genreTag {
                TagChip(text: genre)
            }
            if let kbps = selection.kbpsTag {
                TagChip(text: kbps)
            }
            if player.isPlayingNow(selection) {
                LiveTag()
            }
            if let remaining = player.sleepRemaining {
                HStack(spacing: 4) {
                    Image(systemName: "timer")
                        .font(.system(size: 10, weight: .semibold))
                    Text(remaining)
                        .font(Theme.mono(12, weight: .semibold))
                }
                .foregroundStyle(Theme.accent)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .overlay(Capsule().stroke(Theme.accentLine, lineWidth: 1))
            }
        }
        .lineLimit(1)
    }

    private var playButton: some View {
        let active = player.isPlayingNow(selection)
        return Button {
            Haptics.tap()
            player.toggle(selection)
        } label: {
            ZStack {
                Circle()
                    .fill(player.isBusy ? AnyShapeStyle(Theme.card2) : AnyShapeStyle(Theme.accentGradient))
                if player.isBusy {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(Theme.accent)
                } else {
                    Image(systemName: active ? "pause.fill" : "play.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Theme.accentOn)
                        .offset(x: active ? 0 : 1.5)
                }
            }
            .frame(width: 60, height: 60)
            .overlay(Circle().stroke(player.isBusy ? Theme.line : Color.clear, lineWidth: 1))
            .shadow(color: player.isBusy ? .clear : Theme.glow, radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(active ? L10n.t("Pause") : L10n.t("Play"))
    }

    private var controlsRow: some View {
        HStack(spacing: 6) {
            controlButton("die.face.5", label: L10n.t("Surprise me")) {
                randomStation()
            }
            controlButton(favOn ? "heart.fill" : "heart",
                          label: L10n.t("Favorite"),
                          active: favOn,
                          disabled: selection.station == nil) {
                toggleFavorite()
            }
            controlButton("timer",
                          label: L10n.t("Sleep timer"),
                          active: player.sleepEnd != nil) {
                tapSleep()
            }
            controlButton("camera", label: L10n.t("Live view")) {
                openLive()
            }
            controlButton("square.and.arrow.up", label: L10n.t("Postcard")) {
                Haptics.tap()
                showShare = true
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)
                .padding(.horizontal, 15)
        }
    }

    private func controlButton(_ symbol: String, label: String, active: Bool = false,
                               disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(disabled ? Theme.faint : (active ? Theme.accent : Theme.dim))
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(active ? Theme.tint : Color.clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .accessibilityLabel(label)
    }

    // MARK: - Actions

    private func select(_ station: Station, playNow: Bool, hideHint: Bool) {
        let source = NowPlayingSource.station(station)
        selection = source
        UserDefaults.standard.set(station.id, forKey: "globelive.last")
        fly = FlyCommand(station.lat, station.lng)
        if hideHint { hintVisible = false }
        if playNow { player.play(source) }
    }

    private func selectTop(_ top: TopStation) {
        selection = .top(top)
        hintVisible = false
        showExplore = false
        player.play(.top(top))
    }

    private func randomStation() {
        let all = StationCatalog.stations
        guard !all.isEmpty else { return }
        let currentID = selection.stationID
        var pick = all[Int.random(in: 0..<all.count)]
        var tries = 0
        while pick.id == currentID && tries < 10 {
            pick = all[Int.random(in: 0..<all.count)]
            tries += 1
        }
        select(pick, playNow: true, hideHint: true)
        showToast("\(pick.cityName) · \(pick.genreName)")
        Haptics.tap()
    }

    private func toggleFavorite() {
        guard let station = selection.station else { return }
        switch favorites.toggle(station.id, isPro: store.isPro) {
        case .added:
            Haptics.tap()
            showToast(L10n.t("Saved"))
        case .removed:
            Haptics.tap()
            showToast(L10n.t("Removed"))
        case .limitReached:
            Haptics.warning()
            paywallReason = .favorites
            showPro = true
        }
    }

    private func tapSleep() {
        Haptics.tap()
        if !store.isPro {
            paywallReason = .sleep
            showPro = true
        } else {
            showSleepPicker = true
        }
    }

    private func chooseSleep(_ minutes: Int?) {
        player.setSleep(minutes: minutes)
        if let minutes {
            showToast(L10n.f("Sleeping in %ld min", minutes))
        } else {
            showToast(L10n.t("Sleep timer off"))
        }
        Haptics.tap()
    }

    private func openLive() {
        guard let station = selection.station else {
            showToast(L10n.t("No public camera here yet — the satellite view still shows this city."))
            return
        }
        Haptics.tap()
        liveTarget = LiveTarget(station: station, camera: nil)
    }

    private func openCamera(_ cam: Camera) {
        showExplore = false
        hintVisible = false
        fly = FlyCommand(cam.lat, cam.lng)
        var nearest: Station?
        var best = 400.0
        for station in StationCatalog.stations {
            let distance = Geo.haversineKm(lat1: cam.lat, lng1: cam.lng, lat2: station.lat, lng2: station.lng)
            if distance < best {
                best = distance
                nearest = station
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
            liveTarget = LiveTarget(station: nearest, camera: cam)
        }
    }

    private func hideHint() {
        guard hintVisible else { return }
        withAnimation(.easeOut(duration: 0.4)) { hintVisible = false }
    }

    private func showToast(_ text: String) {
        let message = ToastMessage(text: text)
        withAnimation(.easeOut(duration: 0.2)) { toast = message }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.9) {
            if toast?.id == message.id {
                withAnimation(.easeIn(duration: 0.25)) { toast = nil }
            }
        }
    }
}
