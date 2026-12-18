# GlobeLive · App Store 上架指南

本文件是 GlobeLive 的商店元数据、内购与提审备注底稿；后台标识一览见
`memory/topics/ios-app-matrix/docs/app-store-connect.md`。

## 1. 后台标识

| 项 | 值 |
| --- | --- |
| App 名称 | GlobeLive |
| Bundle ID | `com.qgg.globelive` |
| SKU | `com-qgg-globelive` |
| 主语言 | 简体中文（zh-Hans） |
| 版本 | `1.0.0`（build `1`） |
| 内购 | `com.qgg.globelive.pro`，非消耗型，`$0.99` / 国区 `¥8.00`，家人共享 |
| 描述文件 | `GlobeLive AppStore`（`IOS_APP_STORE`，证书 `388TD3UDKT`，UUID `98cb7be6-ae12-4ea0-89d8-e29a3f363e1f`） |
| 隐私政策 | https://qinjiasu.github.io/GlobeLive/privacy-policy.html |
| 支持页 | https://qinjiasu.github.io/GlobeLive/support.html |
| 营销页 | https://qinjiasu.github.io/GlobeLive/ |
| 支持邮箱 | gegesuiyuan@gmail.com |

## 2. 商店文案

**副标题（30 字内）**
> 3D 地球仪听全球公开电台与实景

**推广文本（170 字内）**
> 转动蓝海绿陆的 3D 地球仪，点亮一座城市，就能听见当地的公开电台，再看一眼 NASA 卫星实景与街头公开摄像头。76 家公开电台、67 座城市，锁屏也能接着听。免费下载，$0.99 终身买断解锁无限收藏、睡眠定时与高清无水印明信片。

**描述**

> 把世界握在手里：转一下地球仪，听一座城。
>
> · 蓝海绿陆 3D 地球仪：正面城市地名自动避让，拖一拖就转、点一下城市就飞过去，还有随机漫游带你去陌生的城市
> · 76 家公开电台直连：西雅图 KEXP、巴黎 FIP、东京 Retro-Ko、伦敦 BBC World Service、香港华语 HITS、北京德云社相声、广州 891 音乐台…… 原生 AVPlayer 直连公开直播流，锁屏与后台也能继续听
> · 全球热播榜：Radio Browser 按投票排行的公开电台，点开即听
> · NASA 卫星实景：每座城市一张真彩色卫星图，没有覆盖时自动换地形底图
> · 公开实景摄像头：纽约、伦敦、香港、旧金山、洛杉矶、西雅图、多伦多、赫尔辛基、楚格峰等 16 路公开摄像头实时快照，每 30 秒自动刷新
> · 明信片分享卡：一键生成竖版明信片，分享纯属自愿
> · 白天 / 晚上与中英双语：跟随系统或一键切换
>
> 免费版永久开放 3D 地球仪、全部 76 家电台与热播榜、卫星实景、公开摄像头、随机漫游，以及最多 3 个收藏城市与带水印的 720×900 明信片。
> GlobeLive Pro（$0.99 / ¥8.00 一次性买断，不是订阅，支持家人共享）解锁：无限收藏夹、15 / 30 / 60 分钟睡眠定时停播、1080×1350 无水印高清明信片。
>
> 边界说清楚：GlobeLive 没有账号、没有服务器、没有广告或分析 SDK；它只把你的 iPhone 直接连到各电台的公开直播流、NASA 公开卫星图与公开摄像头快照，不录制、不存储、不二次分发，也不提供任何电视直播。数据与画面版权归各电台与摄像头所有者。

**关键词（100 字符内）**
> 地球仪,电台,广播,收音机,世界,实景,摄像头,卫星,3D,radio,globe,world

**分类**：娱乐（Entertainment）· 次要分类：音乐（Music）
**年龄分级**：4+
**版权**：© 2026 xiangqin cao

## 3. 内购配置

1. App Store Connect → 该 App → 「App 内购买项目」→ 新建：
   - 类型：**非消耗型**
   - 产品 ID：`com.qgg.globelive.pro`
   - 参考名称：`GlobeLive Pro`
   - 价格：`$0.99`（美区价点，国区自动 `¥8.00`）
   - 家人共享：**开启**
   - 显示名称（zh-Hans）：`GlobeLive Pro 终身版`
   - 描述（zh-Hans）：`解锁无限收藏夹、睡眠定时停播与 1080×1350 无水印高清明信片，一次买断，终身使用。`
   - 英文（en-US）：`GlobeLive Pro Lifetime` / `Unlock unlimited favorites, the sleep timer and 1080×1350 HD postcards. Pay once, keep forever.`
2. 可用地区：全部 175 个地区（走 `/v1/inAppPurchaseAvailabilities`，`availableInNewTerritories = true`）。
3. 上传内购审核截图（付费墙页）。

本地调试用 `Resources/GlobeLive.storekit`（同一产品 ID，`$0.99`，家人共享）。

## 4. 截图与预览

6.9 英寸（iPhone 17 Pro Max / 16 Pro Max）至少 3 张：

1. 主屏：3D 地球仪 + 当前电台卡（蓝海绿陆、城市地名、LIVE 标签）
2. 探索面板：地区筛选 + 城市列表 + 全球热播
3. 实景面板：NASA 卫星实景 + 公开摄像头快照
4. 明信片：720×900 免费版与付费墙（`$0.99 · 终身买断`）
5. 设置页：Pro 卡、收藏、睡眠定时、外观、反馈邮件、去评分

真机录屏：拖动地球 → 点城市播放 → 探索面板切城 → 实景刷新 → 明信片 / 付费墙，30–60 秒即可应付 `Guideline 2.1` 的例行核查。

## 5. 隐私问卷（App Privacy）

- **不收集任何数据**（Data Not Collected）。
- 隐私政策 URL 用上表地址；支持 URL 同上。
- 补充说明：App 直接连接公开电台流、NASA GIBS、公开摄像头与 Radio Browser 公开接口；不请求定位、通知、相机、麦克风、相册权限；偏好只存本机 `UserDefaults`。

## 6. 审核备注（App Review Information）

> GlobeLive is a 3D globe radio and live-view app. All stations are public radio streams played directly with AVPlayer; satellite imagery comes from NASA GIBS and camera snapshots from public webcam endpoints.
> 1) Free features: the full 3D globe, all 76 public radio stations, the Radio Browser top-voted list, NASA satellite views, public cameras, random roam, day/night and Chinese/English. Free users can save up to 3 favorite cities and export a 720×900 postcard with a small @Qgg1688 watermark.
> 2) GlobeLive Pro is a one-time non-consumable purchase ($0.99, product ID `com.qgg.globelive.pro`, family shareable) that unlocks unlimited favorites, a 15/30/60-minute sleep timer and a 1080×1350 postcard with no watermark. Restore Purchase works.
> 3) The app contains no television broadcasts and no video playback — only public radio audio streams and still camera snapshots. It does not record or redistribute any stream.
> 4) No account, no tracking, no ads, no analytics SDK. Background audio is used only so a radio station keeps playing on the lock screen.

## 7. 常见驳回与应对

| 可能的问题 | 应对 |
| --- | --- |
| `2.1` Information Needed（例行） | 附真机录屏 + 上面那段审核备注，说明电台为公开流、无电视直播 |
| `5.2.5` / 版权（收音机内容） | 说明只直连公开电台直播流，不录制、不下载、不提供点播歌曲；如某台被投诉，可在远端表里移除该台 |
| `5.1.1` 隐私说明不清 | 隐私政策已写明「不收集任何数据」，问卷选 Data Not Collected |
| 内购审核截图缺失 | 先在付费墙截图，再在被拒的内购上补传 |
| `3.1.2` 订阅条款 | 非消耗型一次性买断，无订阅；付费墙已写明「无订阅，一次买断」 |

## 8. 构建与签名

1. 纯编译校验：云端 `macos-15` + XcodeGen + `xcodebuild build`（在 `Qinjiasu/ValuesCalc` 的统一流水线里加 `GlobeLive`）。
2. 正式签名与上传：走 `ios-apps/ValuesCalc/scripts/release_all.sh` 的统一链路
   （`Apple Distribution` 证书 `388TD3UDKT` + 描述文件 `GlobeLive AppStore`，UUID `98cb7be6-ae12-4ea0-89d8-e29a3f363e1f`）。
3. `xcrun altool` 上传即使失败也可能返回退出码 0，务必解析日志里的真实结果。
