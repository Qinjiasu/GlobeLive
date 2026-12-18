# GlobeLive

**3D 地球仪 · 全球公开电台 · 实景**：转动蓝海绿陆的正交投影地球仪，点亮一座城市就能听当地的公开电台（原生 `AVPlayer` 直连各家公开直播流），再看 NASA GIBS 卫星实景与公开摄像头快照。免费版开放全部核心体验；`$0.99` 终身买断 Pro 解锁无限收藏夹、睡眠定时停播与 1080×1350 无水印明信片。

| | |
|---|---|
| Bundle ID | `com.qgg.globelive` |
| SKU | `com-qgg-globelive` |
| 显示名称 | GlobeLive |
| 最低系统 | iOS 17.0 |
| Swift | 5.0（Xcode 26 / macos-15 runner，`SWIFT_STRICT_CONCURRENCY: minimal`） |
| 工程生成 | XcodeGen（`project.yml`） |
| Team ID | `A24PNS4YTS` |
| 价格 | 免费下载 + `$0.99` 终身买断 Pro（`com.qgg.globelive.pro`，非消耗型） |
| 支持邮箱 | gegesuiyuan@gmail.com |
| 常驻入口 | `https://x.com/Qgg1688` |
| 官网 | <https://qinjiasu.github.io/GlobeLive/> |

## 功能与边界

- **地球仪**：`GlobeView`（UIKit + CoreGraphics，CADisplayLink 60fps）按 Mini-App 的同一套正交投影绘制；蓝海绿陆、正面城市地名（防重叠，当前城市优先）、中心抬高、`5px` 起步 / `14px` 拖拽阈值、单帧增量惯性衰减 `0.94`、`42pt` 城市命中半径、`780ms` 飞行缓动。
- **电台**：76 家公开电台（67 座城市 / 51 个国家/地区），全部 `https` 直连，不中转、不分段；Radio Browser 热播榜（14 家）在探索面板内按需拉取。
- **实景**：NASA GIBS 真彩色卫星（当天无覆盖或过暗时回退 Blue Marble 地形底图）；16 路内置公开摄像头 + 按需查询新加坡 LTA / Datumfeed 附近摄像头，每 30 秒自动刷新。
- **Pro**：`com.qgg.globelive.pro`，`$0.99`（国区 ¥8.00）非消耗型、支持家人共享。免费版：3 个收藏、720×900 带 `@Qgg1688` 水印明信片；Pro：无限收藏、15/30/60 分钟睡眠定时、1080×1350 无水印明信片。
- **六件套标配**：☀️/🌙 日夜切换（跟随系统 / 白天 / 晚上）、中英双语（`zh-Hans.lproj` + `en.lproj`）、`@Qgg1688` 常驻入口、反馈邮件入口（`gegesuiyuan@gmail.com`）、自愿推荐分享卡（`ImageRenderer`，分享不解锁功能）、设置页「去评分」。
- **零外链**：不引用 `famelack` / `tv.garden`；只直连各公开电台、NASA GIBS、公开摄像头与 Radio Browser 公开接口。没有账号、没有服务器、没有统计 SDK。

## 构建

```bash
brew install xcodegen
cd GlobeLive
xcodegen generate
open GlobeLive.xcodeproj        # Signing & Capabilities 里选 Team A24PNS4YTS
```

静态自检（不需要 Xcode）：

```bash
python3 ../_checks/swiftcheck.py $(find Sources -name "*.swift")   # tree-sitter 语法：0 错误
python3 scripts/symbol_check.py                                    # 符号 / 本地化键交叉检查
```

纯编译校验（CI，不需要证书）：

```bash
xcodebuild build -project GlobeLive.xcodeproj -scheme GlobeLive \
  -destination generic/platform=iOS -configuration Release \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO
```

## 数据与资源

| 资源 | 内容 | 来源 |
|---|---|---|
| `Resources/land.json` | 115 圈 Natural Earth 低精度陆地轮廓（经度/纬度对，~56 KB） | Natural Earth，与 Mini-App 同一份，已离线内置 |
| `Sources/Models/StationCatalog.swift` | 76 家公开电台与 16 路公开摄像头（含中英城市名、时区、坐标、流地址） | `mini-apps/globelive/app.py` |
| 运行时电台 | 直播流 | 各电台官方公开 `https` 流 |
| 运行时热播榜 | 按投票排序的公开电台 | `de1.api.radio-browser.info` |
| 运行时卫星 | 640×640 真彩色 / 地形底图 | `gibs.earthdata.nasa.gov` WMS |
| 运行时摄像头 | 公开快照 | NYC DOT、foto-webcam.eu、TfL、香港运输署、Caltrans、WSDOT、511ON、Digitraffic、新加坡 LTA、Datumfeed |

`scripts/make_icon.py` 可重新生成 `Resources/AppIcon-1024.png`（以及 `Assets.xcassets` 与 `docs/icon.png` 副本）。

## 目录

```
GlobeLive/
├── project.yml                     XcodeGen 工程定义
├── Sources/
│   ├── GlobeLiveApp.swift
│   ├── Models/                     Station / Camera / TopStation / NowPlayingSource / Region / StationCatalog
│   ├── Services/                   RadioPlayer（AVPlayer + 睡眠定时 + 锁屏正在播放）、
│   │                               LiveService（卫星 / 摄像头 / Radio Browser）、
│   │                               GlobeGeometry、GlobePainter、StoreManager、FavoritesStore
│   ├── Support/                    Theme、ColorHex、Appearance、AppLinks、L10n、Haptics、Clock
│   └── Views/
│       ├── ContentView.swift       地球仪主屏（顶栏 / 当前电台卡 / 5 键底栏）
│       ├── GlobeView.swift         UIKit 地球仪（投影、拖拽、惯性、飞行、防重叠地名）
│       ├── GlobeCanvas.swift       UIViewRepresentable 桥接
│       ├── ExploreSheet.swift      探索面板（地区 / 城市 / 实景窗 / 热播榜）
│       ├── SettingsSheet.swift     设置（Pro / 收藏 / 睡眠 / 外观 / 语言 / 反馈 / 评分 / 推荐）
│       ├── ProPaywallView.swift    $0.99 终身买断付费墙
│       ├── LiveSheet.swift         卫星实景 + 公开摄像头
│       ├── PostcardCard.swift      明信片视图（360×450，scale 2/3 → 720×900 / 1080×1350）
│       ├── PostcardSheet.swift     明信片预览 / 分享 / 升级入口
│       └── Components.swift        复用组件、Toast、系统分享与 Safari
├── Resources/                      Info.plist、PrivacyInfo.xcprivacy、Assets.xcassets、land.json、
│                                   GlobeLive.storekit、zh-Hans.lproj / en.lproj
├── scripts/                        make_icon.py、symbol_check.py
└── docs/                           官网 / 隐私政策 / 技术支持（gh-pages 内容，含 .nojekyll）
```

## 发布

- `main` 只放工程源码；`gh-pages` 放 `docs/` 的内容（另带 `.nojekyll`）。
- 官网三页：<https://qinjiasu.github.io/GlobeLive/>、`/privacy-policy.html`、`/support.html`。
- 本仓库不放自己的 CI：签名与上传沿用 `Qinjiasu/ValuesCalc` 的统一打包流水线（先在本仓库 `main` 推送后，把 `GlobeLive` 加进 `scripts/APPS.txt` 即可）。
