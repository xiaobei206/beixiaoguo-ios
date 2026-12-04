## v1.0.5 · openhongguo v1.0.6

- 同步共享 SDK v1.0.6：详情、排行、弹幕请求采用原生 V5 签名与请求元数据；播放取源优先 VideoTab 并按 SDK 有界规则回退。
- 保留失败可回滚的手动匿名身份更换、匿名 SDK/CDN 在线 smoke test 与本地用户数据。
- 设置中新增手动更换匿名设备入口，同时处理本地 SDK 与可选签名回退客户端。
- 保留在线匿名 SDK / CDN 播放 smoke test；CI 通过与真实上游播放验收分别记录。

# 贝小果 iOS v1.0.2

维护版，基于 SwiftUI、AVFoundation 与自有 openhongguo Swift SDK v1.0.4。

## 本次更新
- Swift Package 精确依赖升级至 openhongguo v1.0.4；SwiftPM 从 GitHub Release 下载对应 XCFramework 并验证 SHA-256 checksum。
- 同步 SDK `fallback_api` 兼容取源：按上游编码候选请求备用流，同清晰度优先 H.264；ByteVC2/VVC-only 模型会明确拒绝并交由其他播放线路回退。
- 保留现有 iOS 18.0 最低系统要求、AVFoundation 播放器、CENC 源码模块和现有用户数据行为。
- CI 运行核心测试、真实匿名 SDK/CDN 在线 smoke test、iOS Simulator 构建和 iOS device Archive，并为归档与模拟器包生成 SHA-256。

## 安装与签名
Release 附件中的 xcarchive 为未签名设备归档，不能直接在 iPhone 上点击安装；需在 Mac 上用 Xcode 选择自己的 Team 签名，或从本仓库源码生成并运行。Simulator 附件仅用于 iOS 模拟器。

本项目未配置 Apple 分发证书、Provisioning Profile 或 TestFlight 凭据，因此不提供可直接分发的 IPA。真实 iPhone 安装及播放仍需实机验证。
