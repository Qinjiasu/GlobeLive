import SwiftUI

/// 一次「飞向某坐标」的指令；每次新建一个 UUID，视图按 id 判断是否要动画。
struct FlyCommand: Equatable {
    let id: UUID
    let lat: Double
    let lng: Double

    init(_ lat: Double, _ lng: Double) {
        self.id = UUID()
        self.lat = lat
        self.lng = lng
    }
}

struct GlobeCanvas: UIViewRepresentable {
    let stations: [Station]
    let selectedID: String?
    let isNight: Bool
    let isChinese: Bool
    let isPulsing: Bool
    let fly: FlyCommand?
    let onSelect: (Station) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> GlobeView {
        let view = GlobeView()
        let coordinator = context.coordinator
        view.onSelectStation = { station in
            coordinator.parent.onSelect(station)
        }
        view.isNight = isNight
        view.isChinese = isChinese
        view.selectedID = selectedID
        view.setStations(stations)
        return view
    }

    func updateUIView(_ view: GlobeView, context: Context) {
        context.coordinator.parent = self
        view.setStations(stations)
        view.selectedID = selectedID
        view.isNight = isNight
        view.isChinese = isChinese
        view.isPulsing = isPulsing
        if let fly, context.coordinator.lastFlyID != fly.id {
            context.coordinator.lastFlyID = fly.id
            view.fly(toLat: fly.lat, lng: fly.lng)
        }
    }

    final class Coordinator {
        var parent: GlobeCanvas
        var lastFlyID: UUID?

        init(_ parent: GlobeCanvas) {
            self.parent = parent
        }
    }
}
