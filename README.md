# Nexus

> 现代化跨平台视频播放器 —— 手机与电脑双端原生体验

Nexus 是一个基于 Flutter 构建的跨平台视频播放器，融合了 Selene 的播放稳定性与 OrionTV 的交互长处，针对播放中插入广告导致的卡死重播问题做了专门修复。

## ✨ 特性

- 📱 **全平台原生**：Android / iOS / macOS / Windows / Web 一套代码
- ⏩ **广告卡死修复**：智能识别 HLS 插播广告造成的误判完成事件，自动回退播放位置，不再从头重播
- 🎬 **片头/片尾跳过（整剧生效）**：播放时手动标记片头结束点与片尾起点，设置按「视频源 + 剧集 ID」保存，**对该剧所有分集生效**；片头自动 seek 跳过、片尾自动触发下一集，切换分集或换源会自动重新加载对应设置
- ⏯️ **完整播放控制**：拖拽进度条 ±10 秒快进快退、倍速播放、画中画、投屏（DLNA）
- 🔒 **双端锁屏**：桌面与移动端锁屏图标统一放在画面右侧居中、无背景填充；点击锁定后立即隐藏全部控件并屏蔽手势/快捷键，桌面端可用 `ESC` 解锁
- 🔊 **音量独立入口 + 滚轮调节**：桌面端底部栏提供独立音量按钮（hover 展开竖向滑块、点击静音/恢复），也可直接用鼠标滚轮按 ±5 调节并弹出轻量提示条
- 🎛️ **精简控件栏**：桌面端参照手机端重排为单行响应式布局；窄窗口自动把倍速、音量增强、宽屏、网页全屏、窗口置顶等桌面专属能力收进「更多」面板，播放中不再显示中央大按钮
- 🔵 **「更多」提示点**：仅在变更倍速/音量增强等设置后短暂显示约 2 秒，不再长期常驻
- 🔊 **音量增强**：1x / 1.5x / 2x / 3x 增益放大，解决部分视频音量偏小的问题（双端入口，设置持久化）
- 🎨 **Nexus 设计系统**：影院级深色质感 + 靛蓝霓虹渐变 + 玻璃拟态控件（按钮默认无圆底，仅 hover 时淡显）
- 🔄 **自动换源**：播放失败时自动切换视频源；搜索失败可一键重试并恢复播放区域
- 🕐 **全屏状态栏**：手机全屏播放时顶部显示时间与电量
- ⌨️ **桌面全屏修复**：ESC 可靠退出全屏，退出后自动恢复窗口，最大化/最小化按钮可用

## 🛠️ 技术栈

- Flutter 3.x + Dart（项目 SDK 约束 `>=3.4.3 <4.0.0`，`.metadata` 对应 Flutter 3.35.3 / Dart 3.9.2）
- media_kit 播放内核
- 响应式布局，移动端（`MobilePlayerControls`）与桌面端（`PCPlayerControls`）独立控制条，由 `VideoPlayerSurface` 选择

## 📦 构建

### 云端自动构建（GitHub Actions）

推送 `v*` 标签触发 `Build Nexus` 工作流，矩阵并行构建并发布到 Release：

| 作业 | 运行器 | 产物 |
| --- | --- | --- |
| `android` | ubuntu-latest | `nexus-<version>-armv8.apk`、`nexus-<version>-armv7a.apk`（发布签名） |
| `macos` | macos-latest | `nexus-<version>-macos-arm64.dmg`、`nexus-<version>-macos-x86_64.dmg` |
| `windows-x64` | windows-latest | `nexus-<version>-windows-x64-portable.zip` |

`release` 作业汇总全部 artifacts，用 `softprops/action-gh-release@v2` 创建 Release 并附加安装包，同时自动生成 Release Notes。

```bash
git tag v1.6.16
git push origin v1.6.16
```

> **Android 签名**：`android` 作业会从 GitHub Secrets 还原发布密钥，需在仓库 Settings → Secrets and variables → Actions 中配置：
> `ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`、`ANDROID_KEY_PASSWORD`。
> 缺少这些 Secrets 时 Android 作业会失败，但 macOS / Windows 作业不受影响（`fail-fast: false`）。
>
> **iOS**：云端矩阵不含 iOS（需 Apple 签名证书与 macOS 构建环境），请在本地使用 `flutter build ipa --release`。

### 本地构建

```bash
flutter pub get
flutter analyze
flutter build apk --release        # Android
flutter build windows --release    # Windows（需 VS 2022 C++ 桌面开发工作负载 + 开发者模式）
flutter build macos --release      # macOS
flutter build ipa --release        # iOS
```

Windows 原生构建需启用 `flutter config --enable-windows-desktop`，且需 Visual Studio 2022 Build Tools 的「使用 C++ 的桌面开发」工作负载与 Windows 开发者模式（符号链接支持）。

## ⚙️ 手动触发构建

在仓库 **Actions** 页面选择 `Build Nexus` 工作流，点击 **Run workflow** 即可（手动触发只构建并上传 artifacts，不创建 Release）。

## 📌 关于「自动跳过片头片尾」

当前实现是 **手动标记 + 整剧自动跳过**，而不是自动识别。原因是第三方采集源只提供播放地址，不返回每集片头/片尾的时间点或章节元数据，客户端无从得知片头何时结束。要做到全自动识别，需要以下任一前提：

- 数据源/服务端为每集提供片头片尾时间点或章节标记；
- 客户端对视频做画面/字幕/音频指纹分析来定位片头片尾；
- 自建片头片尾时长库并按剧集匹配。

在没有上述数据的情况下，手动标记一次即可让整部剧的所有分集自动跳过，是目前最可靠的方案。

## 📄 许可

本项目仅供学习交流使用。
