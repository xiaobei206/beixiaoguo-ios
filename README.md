# 贝小果 iOS

贝小果是独立维护的 iPhone / iPad 短剧浏览与播放客户端。产品功能以 [贝小果 Android](https://github.com/xiaobei206/kaixinguo-android) 为准，iOS 交互采用原生 SwiftUI 与 AVFoundation 实现。

## 当前首发范围

- 推荐、排行榜、新剧和我的等主要入口，以及搜索与热搜。
- 剧集详情、分集列表、多季信息和续播入口。
- 匿名 SDK 数据访问；本地收藏、观看历史和会话恢复。
- 基于 AVFoundation 的播放、进度记录、下一集、清晰度/倍速等播放器能力。
- iPhone / iPad 自适应布局、系统深浅色、错误与空状态。

具体可用性以当前 Release 说明及已验证的 CI 结果为准。服务端匿名权限、内容上下架及媒体格式会影响个别剧集。

## SDK

本项目只使用自己的正式 SDK 发行线：

- Swift Package: [xiaobei206/openhongguo](https://github.com/xiaobei206/openhongguo)
- 固定版本：`1.0.0`
- 通过 SDK 自己的 GitHub Release 下载 `OpenhongguoCore.xcframework`，Package.swift 内置 checksum 校验。
- 不引用上游维护者的 SDK 分支或滚动 main。

## 构建

需要 macOS、Xcode 16 或更新版本，以及 XcodeGen：

```sh
brew install xcodegen
git clone https://github.com/xiaobei206/beixiaoguo-ios.git
cd beixiaoguo-ios
xcodegen generate
open Beixiaoguo.xcodeproj
```

在 Xcode 的 Signing & Capabilities 中选择自己的 Apple 开发团队，然后连接 iPhone / iPad 运行。也可以执行：

```sh
swift test --package-path KaixinguoKit
xcodebuild build -project Beixiaoguo.xcodeproj -scheme Beixiaoguo \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Release 与签名

GitHub Actions 在 macOS runner 上解析 Swift Package、运行单元测试、构建 iOS Simulator 版本并归档 iOS 设备构建。没有 Apple 开发者证书时，Release 提供的是未签名 Xcode 构建归档/模拟器产物，不是可直接安装的 IPA。

要安装到自己的设备，请从源代码用 Xcode 打开工程，配置自己的 Team 后运行；免费 Apple ID 的个人签名有有效期限制。正式 Ad Hoc / TestFlight 分发需要合法的 Apple Developer Program 账户、证书和相应配置文件。

## 隐私与限制

- 收藏、观看历史及播放位置保存在本机，不上传到本项目服务器。
- 首次启动需要网络连接以注册 SDK 匿名设备并加载内容。
- 需要登录的内容不会因客户端而获得访问权限。
- 当前播放器能力受 SDK 返回的媒体地址、编码、系统解码器及媒体封装格式限制；分段 HLS/DASH 是否支持需以实际播放链路为准。
- AirPlay / 画中画等系统能力须在真实设备和对应系统版本验证。

## 致谢

本项目借鉴了 [kadaliao/kaixinguo-ios](https://github.com/kadaliao/kaixinguo-ios) 的 SwiftUI、播放器、数据模型和测试设计。相关 MIT 许可保留于仓库。SDK 由 [xiaobei206/openhongguo](https://github.com/xiaobei206/openhongguo) 提供。

## 免责声明

仅供学习与研究使用。内容及服务归相应权利人所有，使用者应遵守适用法律法规、平台规则及 SDK 免责声明。
