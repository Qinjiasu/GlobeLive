import SwiftUI

/// 探索面板：地区筛选 + 全部城市电台 + 公开实景窗 + Radio Browser 全球热播。
struct ExploreSheet: View {
    let selection: NowPlayingSource
    let onPickStation: (Station) -> Void
    let onPickTop: (TopStation) -> Void
    let onPickCamera: (Camera) -> Void

    @EnvironmentObject private var favorites: FavoritesStore
    @Environment(\.dismiss) private var dismiss

    @State private var region: Region = .all
    @State private var topStations: [TopStation] = []
    @State private var topLoading = false

    private var filtered: [Station] {
        StationCatalog.stations.filter { region == .all || StationCatalog.region(of: $0) == region }
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: L10n.t("Explore")) { dismiss() }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    regionChips
                    cityList
                    camsSection
                    topSection
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
        }
        .background(Theme.sheet.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .task {
            guard topStations.isEmpty else { return }
            topLoading = true
            topStations = await LiveService.shared.topStations()
            topLoading = false
        }
    }

    // MARK: - Regions

    private var regionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Region.allCases) { item in
                    Button {
                        region = item
                        Haptics.select()
                    } label: {
                        Text(item.title)
                            .font(.system(size: 14, weight: region == item ? .semibold : .regular))
                            .foregroundStyle(region == item ? Theme.bg1 : Theme.dim)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(region == item ? Theme.ink : Color.clear))
                            .overlay(Capsule().stroke(region == item ? Color.clear : Theme.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
        .padding(.bottom, 12)
    }

    // MARK: - Cities

    private var cityList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(filtered) { station in
                Button {
                    Haptics.tap()
                    onPickStation(station)
                } label: {
                    HStack(spacing: 11) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 4) {
                                Text(station.cityName)
                                    .font(.system(size: 16.5))
                                    .foregroundStyle(station.id == selection.stationID ? Theme.accent : Theme.ink)
                                if favorites.isFavorite(station.id) {
                                    Text("♥")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Theme.accent)
                                }
                            }
                            Text("\(station.name) · \(station.genreName)")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.faint)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 6)
                        Text("\(station.kbps)k")
                            .font(.system(size: 12.5))
                            .foregroundStyle(Theme.faint)
                    }
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Theme.line).frame(height: 1)
                }
            }
        }
    }

    // MARK: - Cameras

    private var camsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            PanelTitle(text: L10n.t("Live cameras"))
            NoteText(text: L10n.t("Tap for a live snapshot of the street."))
                .padding(.bottom, 4)
            ForEach(StationCatalog.cameras) { cam in
                Button {
                    Haptics.tap()
                    onPickCamera(cam)
                } label: {
                    HStack(spacing: 11) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cam.label)
                                .font(.system(size: 16.5))
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.leading)
                            Text("\(cam.cityName) · \(L10n.t("Public webcam · live snapshot"))")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.faint)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 6)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.faint)
                    }
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Theme.line).frame(height: 1)
                }
            }
        }
    }

    // MARK: - Top voted

    private var topSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            PanelTitle(text: L10n.t("Most voted · Radio Browser"))
            NoteText(text: L10n.t("Public stations by votes — tap to listen."))
                .padding(.bottom, 4)
            if topLoading && topStations.isEmpty {
                HStack(spacing: 8) {
                    ProgressView()
                        .progressViewStyle(.circular)
                    Text(L10n.t("Loading…"))
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.faint)
                }
                .padding(.vertical, 14)
            }
            ForEach(topStations) { item in
                Button {
                    Haptics.tap()
                    onPickTop(item)
                } label: {
                    HStack(spacing: 11) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .font(.system(size: 16.5))
                                .foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.leading)
                            Text([item.country, item.genre].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.faint)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 6)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.faint)
                    }
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Theme.line).frame(height: 1)
                }
            }
        }
    }
}
