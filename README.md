# Nexus

> 现代化跨平台视频播放器 —— 手机与电脑双端原生体验

Nexus 是一个基于 Flutter 构建的跨平台视频播放器，融合了 Selene 的播放稳定性与 OrionTV 的交互长处，针对播放中插入广告导致的卡死重播问题做了专门修复。

## ✨ 特性

- 📱 **全平台原生**：Android / iOS / macOS / Windows / Web 一套代码
- ⏩ **广告卡死修复**：智能识别 HLS 插播广告造成的误判完成事件，自动回退播放位置，不再从头重播
- 🎬 **片头/片尾跳过**：可在播放时手动标记片头结束点与片尾起点，自动跳过
- ⏯️ **完整播放控制**：拖拽进度条 ±10 秒快进快退、倍速播放、画中画、投屏（DLNA）
- 🎨 **Nexus 设计系统**：影院级深色质感 + 靛蓝霓虹渐变 + 玻璃拟态控件
- 🔄 **自动换源**：播放失败时自动切换视频源；搜索失败可一键重试并恢复播放区域
- 🔊 **音量增强**：1x / 1.5x / 2x / 3x 增益放大，解决部分视频音量偏小的问题（双端入口，设置持久化）
- 🕐 **全屏状态栏**：手机全屏播放时顶部显示时间与电量
- ⌨️ **桌面全屏修复**：ESC 可靠退出全屏，退出后自动恢复窗口，最大化/最小化按钮可用

## 🛠️ 技术栈

- Flutter 3.x + Dart
- media_kit 播放内核
- 响应式布局，移动端与桌面端独立控制条

## 📦 构建

云端已配置 GitHub Actions，推送 `v*` 标签即可自动生成四个平台的安装包并发布到 Release：

```bash
git tag v1.0.0
git push origin v1.0.0
```

本地构建：

```bash
flutter pub get
flutter analyze
flutter build apk --release        # Android
flutter build windows --release    # Windows
flutter build macos --release      # macOS
flutter build ipa --release        # iOS
```

## ⚙️ 手动触发构建

在仓库 **Actions** 页面选择 `Build Nexus` 工作流，点击 **Run workflow** 即可。

## 📄 许可

本项目仅供学习交流使用。
