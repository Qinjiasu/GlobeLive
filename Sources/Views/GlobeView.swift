import UIKit

/// 正交投影的 3D 地球仪：蓝海绿陆、正面城市地名（带防重叠）、中心抬高、
/// 14px 拖拽阈值与 42px 城市命中半径，全部与 Mini-App 六轮打磨后的手感一致。
final class GlobeView: UIView {
    var onSelectStation: ((Station) -> Void)?

    private var stations: [Station] = []

    var selectedID: String? {
        didSet { if oldValue != selectedID { setNeedsDisplay() } }
    }

    var isNight: Bool = true {
        didSet { if oldValue != isNight { setNeedsDisplay() } }
    }

    var isChinese: Bool = true {
        didSet { if oldValue != isChinese { setNeedsDisplay() } }
    }

    var isPulsing: Bool = false {
        didSet { if oldValue != isPulsing { updateDisplayLink() } }
    }

    // 与 Mini-App 相同的初始视角
    private var yaw: CGFloat = 20 * .pi / 180
    private var pitch: CGFloat = 18 * .pi / 180
    private var yawV: CGFloat = 0
    private var pitchV: CGFloat = 0

    // 拖动
    private var isDragging = false
    private var dragStart: CGPoint = .zero
    private var dragLast: CGPoint = .zero
    private var dragYaw: CGFloat = 0
    private var dragPitch: CGFloat = 0
    private var dragMoved: CGFloat = 0

    // 飞向某座城市
    private struct FlyAnim {
        let t0: CFTimeInterval
        let dur: CFTimeInterval
        let yaw0: CGFloat
        let yaw1: CGFloat
        let pitch0: CGFloat
        let pitch1: CGFloat
    }
    private var flyAnim: FlyAnim?

    // 帧循环
    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private let pulseStart: CFTimeInterval = CACurrentMediaTime()

    // 每次绘制后缓存的屏幕几何
    private var viewW: CGFloat = 0
    private var viewH: CGFloat = 0
    private var globeR: CGFloat = 0
    private var globeCX: CGFloat = 0
    private var globeCY: CGFloat = 0
    private var pinPoints: [String: CGPoint] = [:]
    private var pinDepths: [String: CGFloat] = [:]

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
        isMultipleTouchEnabled = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        setNeedsDisplay()
    }

    func setStations(_ list: [Station]) {
        if stations.count == list.count && stations.first?.id == list.first?.id && stations.last?.id == list.last?.id {
            return
        }
        stations = list
        setNeedsDisplay()
    }

    /// 平滑飞到某个坐标（最短弧线，780ms 缓动）。
    func fly(toLat lat: Double, lng: Double) {
        let pyr = CGFloat.pi / 180
        var y1 = CGFloat(lng) * pyr
        let y0 = yaw
        while y1 - y0 > .pi { y1 -= 2 * .pi }
        while y1 - y0 < -.pi { y1 += 2 * .pi }
        yawV = 0
        pitchV = 0
        flyAnim = FlyAnim(t0: CACurrentMediaTime(),
                          dur: 0.78,
                          yaw0: y0,
                          yaw1: y1,
                          pitch0: pitch,
                          pitch1: min(1.2, max(-1.2, CGFloat(lat) * pyr)))
        startDisplayLink(fps: 60)
    }

    // MARK: - Display link

    private func startDisplayLink(fps: Float) {
        if displayLink == nil {
            let link = CADisplayLink(target: self, selector: #selector(step(_:)))
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 60, preferred: fps)
            link.add(to: .main, forMode: .common)
            displayLink = link
            lastTimestamp = CACurrentMediaTime()
        } else {
            displayLink?.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 60, preferred: fps)
            displayLink?.isPaused = false
        }
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    private func updateDisplayLink() {
        let moving = flyAnim != nil || abs(yawV) > 0.0002 || abs(pitchV) > 0.0002
        if moving || isPulsing {
            startDisplayLink(fps: isPulsing && !moving ? 30 : 60)
        } else if displayLink != nil {
            stopDisplayLink()
        }
    }

    @objc private func step(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = max(0, min(0.05, now - lastTimestamp))
        lastTimestamp = now
        var moved = false

        if let anim = flyAnim {
            let k = min(1, CGFloat((now - anim.t0) / anim.dur))
            let e: CGFloat = k < 0.5 ? 2 * k * k : 1 - CGFloat(pow(Double(-2 * k + 2), 2.0)) / 2
            yaw = anim.yaw0 + (anim.yaw1 - anim.yaw0) * e
            pitch = anim.pitch0 + (anim.pitch1 - anim.pitch0) * e
            moved = true
            if k >= 1 { flyAnim = nil }
        } else if !isDragging {
            if abs(yawV) > 0.0002 || abs(pitchV) > 0.0002 {
                let frames = CGFloat(dt * 60)
                yaw += yawV * frames
                pitch = min(1.35, max(-1.35, pitch + pitchV * frames))
                let decay = CGFloat(pow(0.94, Double(frames)))
                yawV *= decay
                pitchV *= decay
                moved = true
            }
        }

        if moved || isPulsing {
            setNeedsDisplay()
        }

        let idle = flyAnim == nil && !isDragging && abs(yawV) <= 0.0002 && abs(pitchV) <= 0.0002
        if idle && !isPulsing {
            stopDisplayLink()
        } else if idle && isPulsing, let link = displayLink, link.preferredFrameRateRange.preferred != 30 {
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 60, preferred: 30)
        }
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        isDragging = true
        flyAnim = nil
        yawV = 0
        pitchV = 0
        let point = touch.location(in: self)
        dragStart = point
        dragLast = point
        dragYaw = yaw
        dragPitch = pitch
        dragMoved = 0
        startDisplayLink(fps: 60)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isDragging, let touch = touches.first else { return }
        let point = touch.location(in: self)
        let dx = point.x - dragStart.x
        let dy = point.y - dragStart.y
        let dist = hypot(dx, dy)
        dragMoved = max(dragMoved, dist)
        if dragMoved < 5 {
            dragLast = point
            return
        }
        let k = 0.72 / max(globeR, 80)
        let stepX = point.x - dragLast.x
        let stepY = point.y - dragLast.y
        dragLast = point
        yaw = dragYaw - dx * k
        pitch = min(1.35, max(-1.35, dragPitch + dy * k))
        yawV = -stepX * k * 0.65
        pitchV = stepY * k * 0.65
        setNeedsDisplay()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isDragging else { return }
        let wasDrag = dragMoved > 14
        isDragging = false
        let point = touches.first?.location(in: self) ?? dragLast
        if !wasDrag {
            yawV = 0
            pitchV = 0
            tap(at: point)
        }
        if abs(yawV) > 0.0002 || abs(pitchV) > 0.0002 {
            startDisplayLink(fps: 60)
        } else {
            updateDisplayLink()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        isDragging = false
        yawV = 0
        pitchV = 0
        updateDisplayLink()
    }

    private func tap(at point: CGPoint) {
        var best: Station?
        var bestDistance: CGFloat = 42
        for station in stations {
            guard let pt = pinPoints[station.id], let z = pinDepths[station.id], z > 0.02 else { continue }
            let distance = hypot(pt.x - point.x, pt.y - point.y)
            if distance < bestDistance {
                bestDistance = distance
                best = station
            }
        }
        if let best {
            onSelectStation?(best)
        }
    }

    // MARK: - Drawing

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let w = bounds.width
        let h = bounds.height
        guard w > 0, h > 0 else { return }
        viewW = w
        viewH = h
        let R = min(w * 0.47, h * 0.30)
        let cx = w / 2
        let cy = max(R + 64, h * 0.37)
        globeR = R
        globeCX = cx
        globeCY = cy

        ctx.setShouldAntialias(true)
        GlobePainter.paintEarth(ctx, cx: cx, cy: cy, R: R, pitch: pitch, yaw: yaw,
                                palette: GlobePalette.screen(night: isNight))

        let cp = cos(pitch)
        let sp = sin(pitch)
        let cl = cos(yaw)
        let sl = sin(yaw)
        let fx = cp * cl, fy = cp * sl, fz = sp
        let rx = -sl, ry = cl
        let ux = -sp * cl, uy = -sp * sl, uz = cp
        let t = CGFloat(CACurrentMediaTime() - pulseStart)

        pinPoints.removeAll(keepingCapacity: true)
        pinDepths.removeAll(keepingCapacity: true)

        struct LabelItem {
            let station: Station
            let x: CGFloat
            let y: CGFloat
            let z: CGFloat
            let isCurrent: Bool
        }
        var labels: [LabelItem] = []
        labels.reserveCapacity(stations.count)

        let currentColor = isNight ? UIColor(hex: "FFD68E") : UIColor(hex: "B3522A")
        let otherColor = isNight ? UIColor(hex: "FFD696", alpha: 0.95) : UIColor(hex: "1C3444", alpha: 0.65)

        for station in stations {
            let p = GlobeGeometry.vector(lat: station.lat, lng: station.lng)
            let z = p.x * fx + p.y * fy + p.z * fz
            guard z > 0.03 else { continue }
            let sx = p.x * rx + p.y * ry
            let sy = -(p.x * ux + p.y * uy + p.z * uz)
            let x = cx + sx * R
            let y = cy + sy * R
            pinPoints[station.id] = CGPoint(x: x, y: y)
            pinDepths[station.id] = z

            let isCurrent = station.id == selectedID
            let alpha = 0.35 + 0.65 * z
            if isCurrent {
                ctx.setFillColor(currentColor.withAlphaComponent(alpha).cgColor)
                ctx.fillEllipse(in: CGRect(x: x - 5, y: y - 5, width: 10, height: 10))
                if isPulsing {
                    let k = (sin(t * 2.2) + 1) / 2
                    let ringR = 6.5 + k * 14
                    ctx.setStrokeColor(currentColor.withAlphaComponent(0.45 * (1 - k)).cgColor)
                    ctx.setLineWidth(1.4)
                    ctx.strokeEllipse(in: CGRect(x: x - ringR, y: y - ringR, width: ringR * 2, height: ringR * 2))
                }
            } else {
                let a = otherColor.cgColor.alpha * alpha
                ctx.setFillColor(otherColor.withAlphaComponent(a).cgColor)
                ctx.fillEllipse(in: CGRect(x: x - 3.4, y: y - 3.4, width: 6.8, height: 6.8))
            }

            if z > 0.32 {
                labels.append(LabelItem(station: station, x: x, y: y, z: z, isCurrent: isCurrent))
            }
        }

        // 当前城市优先，其次按面朝观察者的程度排序；重叠的不画。
        labels.sort { a, b in
            if a.isCurrent != b.isCurrent { return a.isCurrent }
            return a.z > b.z
        }
        var placed: [CGRect] = []
        placed.reserveCapacity(labels.count)
        let shadow = NSShadow()
        shadow.shadowBlurRadius = 7
        shadow.shadowOffset = .zero
        shadow.shadowColor = isNight ? UIColor.black.withAlphaComponent(0.95) : UIColor.white.withAlphaComponent(0.95)

        for item in labels {
            let text = isChinese
                ? item.station.city
                : (item.station.cityEn.isEmpty ? item.station.city : item.station.cityEn)
            let font: UIFont = item.isCurrent
                ? UIFont.systemFont(ofSize: 14.5, weight: .bold)
                : UIFont.systemFont(ofSize: 11.5, weight: .semibold)
            let tw = (text as NSString).size(withAttributes: [.font: font]).width
            let lx = min(max(item.x, tw / 2 + 8), viewW - tw / 2 - 8)
            let ly = item.y - (item.isCurrent ? 12 : 8)
            let box = CGRect(x: lx - tw / 2 - 6, y: ly - 14, width: tw + 12, height: 17)
            if placed.contains(where: { $0.intersects(box) }) { continue }
            placed.append(box)

            let alpha: CGFloat = item.isCurrent ? 1 : min(0.92, 0.35 + 0.65 * item.z)
            let base: UIColor
            if item.isCurrent {
                base = isNight ? UIColor(hex: "FFF2D4") : UIColor(hex: "15202C")
            } else {
                base = isNight ? UIColor(hex: "F0E6D2") : UIColor(hex: "1B2A38")
            }
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: base.withAlphaComponent(alpha),
                .shadow: shadow,
            ]
            NSAttributedString(string: text, attributes: attrs).draw(at: CGPoint(x: lx - tw / 2, y: ly - 14))
        }
    }
}
