import Foundation
import UIKit

/// 陆地轮廓：从 `land.json`（Natural Earth 低精度海岸线，与 Mini-App 同一份数据）读入，
/// 转成单位向量并细分长边，这样贴着地平线的轮廓是顺着球面走的，不会切弦。
enum GlobeGeometry {
    static let rings: [[Float]] = loadRings()

    private static func loadRings() -> [[Float]] {
        guard let url = Bundle.main.url(forResource: "land", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data),
              let raw = object as? [[Double]] else {
            return []
        }
        var result: [[Float]] = []
        result.reserveCapacity(raw.count)
        for flat in raw {
            let n = flat.count / 2
            guard n >= 3 else { continue }
            var v = [Float](repeating: 0, count: n * 3)
            for i in 0..<n {
                let lng = Float(flat[i * 2] * Double.pi / 180)
                let lat = Float(flat[i * 2 + 1] * Double.pi / 180)
                let cl = cos(lat)
                v[i * 3] = cl * cos(lng)
                v[i * 3 + 1] = cl * sin(lng)
                v[i * 3 + 2] = sin(lat)
            }
            var out: [Float] = []
            out.reserveCapacity(v.count * 2)
            for i in 0..<n {
                let a = i * 3
                let b = ((i + 1) % n) * 3
                out.append(v[a])
                out.append(v[a + 1])
                out.append(v[a + 2])
                let dot = max(-1, min(1, v[a] * v[b] + v[a + 1] * v[b + 1] + v[a + 2] * v[b + 2]))
                let ang = acos(dot)
                if ang > 0.035 {
                    let steps = min(24, Int(ceil(ang / 0.035)))
                    if steps > 1 {
                        for k in 1..<steps {
                            let t = Float(k) / Float(steps)
                            var x = v[a] + (v[b] - v[a]) * t
                            var y = v[a + 1] + (v[b + 1] - v[a + 1]) * t
                            var z = v[a + 2] + (v[b + 2] - v[a + 2]) * t
                            let len = sqrt(x * x + y * y + z * z)
                            let safe = len == 0 ? 1 : len
                            x /= safe
                            y /= safe
                            z /= safe
                            out.append(x)
                            out.append(y)
                            out.append(z)
                        }
                    }
                }
            }
            result.append(out)
        }
        return result
    }

    static func vector(lat: Double, lng: Double) -> (x: CGFloat, y: CGFloat, z: CGFloat) {
        let p = lat * Double.pi / 180
        let l = lng * Double.pi / 180
        let cp = cos(p)
        return (CGFloat(cp * cos(l)), CGFloat(cp * sin(l)), CGFloat(sin(p)))
    }
}
