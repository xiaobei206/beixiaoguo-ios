## v1.0.10 · OpenHongGuo v1.1.3 明文媒体 DRM 误判修复（Build 10）

- SwiftPM 精确锁定自有正式 SDK v1.1.3，使用该版本 Release 的 OpenhongguoCore.xcframework，并由 SwiftPM 校验 checksum。
- 修复明文 video_tab 视频因遗留字段 `gear_des_key` / `check_info` 被误识别为 DRM、继而因缺少内容密钥而无法进入播放器的问题；真正加密媒体的标记与 CENC 路径保持不变。
- CI 验证 SDK 单元测试、在线匿名 SDK smoke test、iOS Simulator 构建、iOS Device Archive 与产物 SHA-256。CI 通过不替代真实 iPhone 的播放、切集、PiP 实机验收。

## v1.0.8 · 手机接力接收（Build 8 · iOS 18.0+）

- 设置新增“接收接力播放”；开启后仅在 App 前台广播 `_kaixinguo-handoff._tcp.` 服务。
- 接收 protocol v1 的剧集 ID、集数和毫秒进度，并调用现代播放器按本机 SDK 解析剧集；不会接受或转发远端媒体 URL/解密密钥。

## v1.0.6 · openhongguo v1.0.8 HEVC DPB 修复（Build 6）

- SwiftPM 精确依赖升级到自有正式 SDK v1.0.8，使用该版本 Release 的 OpenhongguoCore.xcframework 并校验 checksum。
- 同步 HEVC VPS/DPB 感知的 level 归一化修复：level 决策同时考虑画面尺寸、帧率与 VPS 声明的解码图像缓冲容量，避免高参考帧 1080p 流被设置为不满足 DPB 要求的 level。
- 保留 iOS 18.0+ 最低系统目标、SwiftUI/AVFoundation 播放路径、CENC、收藏/历史与手动匿名身份重置；不改播放器控制状态机或本地数据。
- CI 继续运行 Swift 单测、在线匿名 SDK/CDN smoke test、Simulator 构建、Device Archive 与 SHA-256 校验；真实 iPhone 播放仍需实机验收。

## v1.0.4 · openhongguo v1.0.5 与手动匿名设备管理

- SDK 精确依赖升级到自有正式 Release v1.0.5。
- 设置新增“更换匿名设备”，同时重置本机 SDK 与已配置的签名回退身份；不删除收藏、历史、播放进度、缓存或签名设置。
- 重置结果显示在设置页；注册失败时各 SDK 档案会尝试恢复原身份。
- 保留真实匿名 SDK / CDN playback smoke test。上游在线 smoke 若仍返回 110001，不会通过跳过该测试伪造发布成功。

# 贝小果 iOS

贝小果是独立维护的 iPhone / iPad 短剧浏览与播放客户端。产品功能以 [贝小果 Android](https://github.com/xiaobei206/kaixinguo-android) 为准，iOS 交互采用原生 SwiftUI 与 AVFoundation 实现。

## 首发能力

- 推荐、排行榜、新剧、我的等主要入口，以及搜索与热搜。
- 剧集详情、分集列表、多季信息和续播入口。
- 匿名 SDK 数据访问；本地收藏、观看历史和会话恢复。
- AVFoundation 播放、进度记录、下一集、清晰度/倍速等播放器能力。
- iPhone / iPad 布局、系统深浅色、错误与空状态。

实际可用性仍受服务端匿名权限、内容上下架及媒体格式影响。

## v1.0.3 — SDK v1.0.4

- SwiftPM 精确锁定自有正式 SDK v1.0.4，下载 GitHub Release 的 XCFramework 并验证 SHA-256 checksum。
- 同步 V5 播放请求参数、分集内容类型、设备画像与签名请求头；保留现有 AVFoundation 播放器和 CENC 模块。
- 版本由根目录 `.release-version` 统一管理；只有带 `publish-release` 标记的 main 提交在测试、模拟器构建与设备归档通过后才发布。
- 本仓库最低系统为 iOS 18.0。云端设备归档未由 Apple 分发证书签名，不提供可直接安装 IPA；真实 iPhone 播放仍须设备验收。

## SDK

仅使用自有正式 SDK [xiaobei206/openhongguo](https://github.com/xiaobei206/openhongguo) 的 Swift Package 1.1.3，不引用上游维护者的分支或滚动 main。SwiftPM 会从该版本 Release 下载 XCFramework，并校验包内 SHA-256 checksum。

## 构建

需要 macOS、Xcode 16 或更新版本，以及 XcodeGen 和 librsvg：

```sh
brew install xcodegen librsvg
git clone https://github.com/xiaobei206/beixiaoguo-ios.git
cd beixiaoguo-ios
./scripts/generate-icon.sh
xcodegen generate
open Beixiaoguo.xcodeproj
```

在 Xcode 的 Signing & Capabilities 中选择自己的 Apple 开发团队，然后连接 iPhone / iPad 运行。核心单元测试：

```sh
swift test --package-path KaixinguoKit
```

## Release 与签名

GitHub Actions 在 macOS runner 上运行测试，构建 iOS Simulator 版本并归档 iOS 设备构建。没有 Apple 开发者证书时，Release 仅提供未签名 Xcode 设备归档和模拟器产物，不是可直接安装的 IPA。

要安装到自己的设备，请用 Xcode 打开工程，配置自己的 Team 后运行。正式 Ad Hoc / TestFlight 分发需要合法的 Apple Developer Program 账户、证书和相应配置文件。

## 隐私与已知限制

- 收藏、观看历史及播放位置保存在本机。
- 首次启动需要网络连接以注册 SDK 匿名设备并加载内容。
- 需要登录的内容不会因客户端而获得访问权限。
- 播放能力受 SDK 返回的媒体地址、编码、系统解码器及媒体封装格式限制。
- AirPlay、画中画和真实设备行为仍需设备级验证。

## 致谢

本项目借鉴 [kadaliao/kaixinguo-ios](https://github.com/kadaliao/kaixinguo-ios) 的 SwiftUI、播放器、数据模型和测试设计，相关 MIT 许可保留于仓库。SDK 由 [xiaobei206/openhongguo](https://github.com/xiaobei206/openhongguo) 提供。

仅供学习与研究使用。请遵守适用法律法规、平台规则及 SDK 免责声明。
