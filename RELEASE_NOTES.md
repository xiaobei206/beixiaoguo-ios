# 贝小果 iOS v1.0.0

首个独立 iOS 版本，基于 SwiftUI、AVFoundation 与自有 openhongguo Swift SDK 1.0.0。

## 首发能力
- 推荐、排行榜、新剧、我的、搜索及热搜浏览。
- 剧集详情、季/集浏览、收藏、观看历史和会话恢复。
- AVPlayer 播放链路、播放进度、下一集及播放器基础控制。
- iPhone / iPad 原生界面；SDK 匿名设备与本地数据存储。

## SDK
使用 https://github.com/xiaobei206/openhongguo 的正式 Swift Package 1.0.0，不引用维护者的分支包。XCFramework 下载及 checksum 验证由 SwiftPM 执行。

## 安装说明
Release 附件中的 xcarchive 为未签名设备归档，不能直接在 iPhone 上点击安装；需在 Mac 上解压后用 Xcode 选择自己的 Team 签名，或从本仓库源码生成并运行。Simulator 附件仅用于 iOS 模拟器，不可安装到真实 iPhone。

本 Release 不包含可直接分发的 IPA：仓库未配置 Apple 分发证书、Provisioning Profile 或 TestFlight 凭据。

## 已知限制
- 需要登录的内容不可匿名播放。
- 媒体格式兼容性、AirPlay、画中画和真实设备行为仍需设备级验证。
- Release 不含签名后的可安装 IPA。
