import SwiftUI

/// 实景面板要展示的目标：某座城市的电台（配 NASA 卫星实景）或某一路摄像头。
struct LiveTarget: Identifiable {
    let id = UUID()
    let station: Station?
    let camera: Camera?
}

/// 实景面板：NASA GIBS 卫星实景 + 公开摄像头实时快照（每 30 秒自动刷新）。
struct LiveSheet: View {
    let target: LiveTarget

    @Environment(\.dismiss) private var dismiss

    @State private var satellite: UIImage?
    @State private var satLoading = true
    @State private var cameras: [Camera] = []
    @State private var camImages: [String: UIImage] = [:]
    @State private var camTimes: [String: String] = [:]
    @State private var camLoading = true

    private let refreshTimer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private var titleText: String {
        if let camera = target.camera { return camera.label }
        if let station = target.station { return "\(station.cityName) · \(L10n.t("Live view"))" }
        return L10n.t("Live view")
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: titleText) { dismiss() }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let station = target.station {
                        satelliteCard(station)
                    }
                    if camLoading {
                        HStack(spacing: 8) {
                            ProgressView()
                                .progressViewStyle(.circular)
                            Text(L10n.t("Loading…"))
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.faint)
                        }
                        .padding(.vertical, 8)
                    }
                    ForEach(cameras) { cam in
                        cameraCard(cam)
                    }
                    if !camLoading && cameras.isEmpty {
                        NoteText(text: L10n.t("No public camera here yet — the satellite view still shows this city."))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
        }
        .background(Theme.sheet.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .task { await firstLoad() }
        .onReceive(refreshTimer) { _ in
            guard !cameras.isEmpty else { return }
            Task { await reloadAll() }
        }
    }

    // MARK: - Loading

    private func firstLoad() async {
        if let station = target.station {
            satLoading = true
            satellite = await LiveService.shared.satellite(for: station)
            satLoading = false
        }

        if let camera = target.camera {
            cameras = [camera]
        } else if let station = target.station {
            let nearby = StationCatalog.cameras
                .map { (cam: $0, distance: Geo.haversineKm(lat1: station.lat, lng1: station.lng, lat2: $0.lat, lng2: $0.lng)) }
                .filter { $0.distance < 160 }
                .sorted { $0.distance < $1.distance }
                .prefix(2)
                .map { $0.cam }
            if !nearby.isEmpty {
                cameras = Array(nearby)
            } else {
                cameras = await LiveService.shared.nearbyCameras(lat: station.lat, lng: station.lng)
            }
        }
        camLoading = false
        await reloadAll()
    }

    private func reloadAll() async {
        for cam in cameras {
            await reload(cam)
        }
    }

    private func reload(_ cam: Camera) async {
        let image = await LiveService.shared.cameraImage(cam)
        if let image {
            camImages[cam.id] = image
            camTimes[cam.id] = Clock.nowTime()
        }
    }

    // MARK: - Cards

    private func satelliteCard(_ station: Station) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Theme.card3
                if let satellite {
                    Image(uiImage: satellite)
                        .resizable()
                        .scaledToFit()
                } else if satLoading {
                    VStack(spacing: 8) {
                        ProgressView()
                            .progressViewStyle(.circular)
                        Text(L10n.t("Loading…"))
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.faint)
                    }
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "globe.americas.fill")
                            .font(.system(size: 34))
                            .foregroundStyle(Theme.faint)
                        Text(L10n.t("Satellite image unavailable"))
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.faint)
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .clipped()

            HStack(spacing: 6) {
                Text("\(L10n.t("Satellite · NASA GIBS")) · \(station.cityName)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.dim)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    private func cameraCard(_ cam: Camera) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Theme.card3
                if let image = camImages[cam.id] {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    VStack(spacing: 8) {
                        ProgressView()
                            .progressViewStyle(.circular)
                        Text(L10n.t("Loading…"))
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.faint)
                    }
                }
            }
            .frame(height: 210)
            .frame(maxWidth: .infinity)
            .clipped()

            HStack(spacing: 8) {
                Text("\(cam.label) · \(L10n.t("Public webcam · live snapshot"))")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.dim)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let stamp = camTimes[cam.id] {
                    Text(stamp)
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.faint)
                }
                Button {
                    Haptics.tap()
                    Task { await reload(cam) }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .bold))
                        Text(L10n.t("Refresh"))
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}
