## v1.0.10 · 升级 OpenHongGuo v1.1.3（Build 10 · iOS 18.0+）

- SwiftPM 精确依赖升级到自有正式 SDK v1.1.3，并使用对应 GitHub Release 的 XCFramework / checksum。
- 修复明文 video_tab 视频携带遗留 `gear_des_key` / `check_info` 字段时，被错误识别为 DRM、因缺少内容密钥而无法起播的问题；保留真正加密媒体的 CENC 路径。
- CI 包含 Swift 单测、在线匿名 SDK/CDN smoke test、模拟器构建、设备归档与 SHA-256 检查。CI 通过不替代真实 iPhone 播放验收。

## v1.0.7 · 升级 openhongguo v1.1.0（Build 7 · iOS 18.0+）

- SwiftPM 精确依赖升级到自有正式 SDK v1.1.0（源码 commit `a2f0299e02a2a7a83d2a70de2ba3cff377d3c9a9`），下载该版本 XCFramework 并校验 checksum。
- 保留 iOS 18.0+ 最低系统目标、SwiftUI / AVFoundation、CENC、收藏、观看历史和手动匿名身份恢复逻辑。
- CI 重新执行 Swift 单测、在线匿名 SDK/CDN smoke test、Simulator 构建、Device Archive 与 SHA-256 校验。
- CI 通过不代表真实 iPhone 安装、播放、PiP 和连续切集已经实机验收。

## v1.0.6 · openhongguo v1.0.8 HEVC DPB 修复（Build 6）

- SwiftPM 精确依赖升级到自有正式 SDK v1.0.8，使用该版本 Release 的 OpenhongguoCore.xcframework 并校验 checksum。
- 同步 HEVC VPS/DPB 感知的 level 归一化修复：level 决策同时考虑画面尺寸、帧率与 VPS 声明的解码图像缓冲容量，避免高参考帧 1080p 流被设置为不满足 DPB 要求的 level。
- 保留 iOS 18.0+ 最低系统目标、SwiftUI/AVFoundation 播放路径、CENC、收藏/历史与手动匿名身份重置；不改播放器控制状态机或本地数据。
- CI 继续运行 Swift 单测、在线匿名 SDK/CDN smoke test、Simulator 构建、Device Archive 与 SHA-256 校验；真实 iPhone 播放仍需实机验收。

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
