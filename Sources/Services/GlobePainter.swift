import UIKit

/// 一枚地球在不同场景下的配色：屏幕上是蓝海绿陆，明信片上夜里是黄铜色。
struct GlobePalette {
    let sky0: UIColor
    let sky1: UIColor
    let sky2: UIColor
    let land: UIColor
    let rim: UIColor
    let shade: UIColor
    let halo: UIColor

    static func screen(night: Bool) -> GlobePalette {
        if night {
            return GlobePalette(sky0: UIColor(hex: "1A5288"),
                                sky1: UIColor(hex: "0E3258"),
                                sky2: UIColor(hex: "06182C"),
                                land: UIColor(hex: "3FA46C"),
                                rim: UIColor(hex: "7DD2FF", alpha: 0.55),
                                shade: UIColor(hex: "000000", alpha: 0.45),
                                halo: UIColor(hex: "41A5F5", alpha: 0.20))
        }
        return GlobePalette(sky0: UIColor(hex: "5FB4E8"),
                            sky1: UIColor(hex: "2F85C6"),
                            sky2: UIColor(hex: "185994"),
                            land: UIColor(hex: "58AC5C"),
                            rim: UIColor(hex: "FFFFFF", alpha: 0.92),
                            shade: UIColor(hex: "0F2D50", alpha: 0.26),
                            halo: UIColor(hex: "469BEB", alpha: 0.18))
    }

    static func postcard(night: Bool) -> GlobePalette {
        if night {
            return GlobePalette(sky0: UIColor(hex: "1B3552"),
                                sky1: UIColor(hex: "0D1D31"),
                                sky2: UIColor(hex: "05090F"),
                                land: UIColor(hex: "D8BC84"),
                                rim: UIColor(hex: "FFDEAC", alpha: 0.50),
                                shade: UIColor(hex: "000000", alpha: 0.55),
                                halo: UIColor(hex: "FFCE8C", alpha: 0.16))
        }
        return GlobePalette(sky0: UIColor(hex: "CFE3EA"),
                            sky1: UIColor(hex: "B6CED9"),
                            sky2: UIColor(hex: "93B2C2"),
                            land: UIColor(hex: "3E5E6F"),
                            rim: UIColor(hex: "FFFFFF", alpha: 0.90),
                            shade: UIColor(hex: "14283C", alpha: 0.30),
                            halo: UIColor(hex: "7896AA", alpha: 0.12))
    }
}

/// 正交投影画一枚地球：屏幕 60fps 主循环与明信片渲染共用同一套算法。
enum GlobePainter {
    static func paintEarth(_ ctx: CGContext, cx: CGFloat, cy: CGFloat, R: CGFloat,
                           pitch: CGFloat, yaw: CGFloat, palette: GlobePalette) {
        guard R > 0 else { return }
        let cp = cos(pitch)
        let sp = sin(pitch)
        let cl = cos(yaw)
        let sl = sin(yaw)
        // 相机基向量：f 指向球心，r 屏幕右，u 屏幕下（已取负号）
        let fx = cp * cl, fy = cp * sl, fz = sp
        let rx = -sl, ry = cl
        let ux = -sp * cl, uy = -sp * sl, uz = cp
        let space = CGColorSpaceCreateDeviceRGB()

        // 1. 外圈光晕
        if let halo = CGGradient(colorsSpace: space,
                                 colors: [palette.halo.cgColor, UIColor.clear.cgColor] as CFArray,
                                 locations: [0, 1]) {
            ctx.drawRadialGradient(halo,
                                   startCenter: CGPoint(x: cx, y: cy), startRadius: R * 0.88,
                                   endCenter: CGPoint(x: cx, y: cy), endRadius: R * 1.38,
                                   options: [])
        }

        // 2. 球体与海洋
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: cx - R, y: cy - R, width: R * 2, height: R * 2))
        ctx.clip()
        if let sky = CGGradient(colorsSpace: space,
                                colors: [palette.sky0.cgColor, palette.sky1.cgColor, palette.sky2.cgColor] as CFArray,
                                locations: [0, 0.62, 1]) {
            ctx.drawRadialGradient(sky,
                                   startCenter: CGPoint(x: cx - R * 0.34, y: cy - R * 0.40), startRadius: R * 0.08,
                                   endCenter: CGPoint(x: cx, y: cy), endRadius: R * 1.02,
                                   options: [.drawsAfterEndLocation])
        }

        // 3. 陆地
        ctx.setFillColor(palette.land.cgColor)
        for ring in GlobeGeometry.rings {
            let count = ring.count / 3
            guard count >= 3 else { continue }
            var pts: [(x: CGFloat, y: CGFloat, z: CGFloat)] = []
            pts.reserveCapacity(count)
            var anyFront = false
            for i in 0..<count {
                let x = CGFloat(ring[i * 3])
                let y = CGFloat(ring[i * 3 + 1])
                let z = CGFloat(ring[i * 3 + 2])
                let sx = x * rx + y * ry
                let sy = -(x * ux + y * uy + z * uz)
                let sz = x * fx + y * fy + z * fz
                if sz >= 0 { anyFront = true }
                pts.append((sx, sy, sz))
            }
            if !anyFront { continue }

            var clipped: [(x: CGFloat, y: CGFloat)] = []
            clipped.reserveCapacity(count + 8)
            for i in 0..<count {
                let a = pts[i]
                let b = pts[(i + 1) % count]
                let ain = a.z >= 0
                let bin = b.z >= 0
                if ain || bin {
                    if ain { clipped.append((a.x, a.y)) }
                    if ain != bin {
                        let t = a.z / (a.z - b.z)
                        clipped.append((a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t))
                    }
                }
            }
            guard clipped.count >= 3 else { continue }
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx + clipped[0].x * R, y: cy + clipped[0].y * R))
            for i in 1..<clipped.count {
                ctx.addLine(to: CGPoint(x: cx + clipped[i].x * R, y: cy + clipped[i].y * R))
            }
            ctx.closePath()
            ctx.fillPath()
        }

        // 4. 高光与暗部
        if let shade = CGGradient(colorsSpace: space,
                                  colors: [UIColor(hex: "FFFFFF", alpha: 0.10).cgColor,
                                           UIColor.clear.cgColor,
                                           palette.shade.cgColor] as CFArray,
                                  locations: [0, 0.5, 1]) {
            ctx.drawRadialGradient(shade,
                                   startCenter: CGPoint(x: cx - R * 0.36, y: cy - R * 0.42), startRadius: R * 0.15,
                                   endCenter: CGPoint(x: cx + R * 0.10, y: cy + R * 0.20), endRadius: R * 1.12,
                                   options: [.drawsBeforeStartLocation])
        }
        ctx.restoreGState()

        // 5. 球体描边
        let rimR = R - 0.4
        ctx.setStrokeColor(palette.rim.cgColor)
        ctx.setLineWidth(1.1)
        ctx.strokeEllipse(in: CGRect(x: cx - rimR, y: cy - rimR, width: rimR * 2, height: rimR * 2))
    }

    /// 给明信片画一张正对某座城市的地球图。
    static func earthImage(lat: Double, lng: Double, diameter: CGFloat, scale: CGFloat, night: Bool) -> UIImage? {
        let side = diameter
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.image { context in
            let cg = context.cgContext
            let r = diameter * 0.355
            let center = side / 2
            GlobePainter.paintEarth(cg,
                                    cx: center, cy: center, R: r,
                                    pitch: CGFloat(lat * Double.pi / 180),
                                    yaw: CGFloat(lng * Double.pi / 180),
                                    palette: GlobePalette.postcard(night: night))
        }
    }
}
