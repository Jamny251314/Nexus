# Nexus 发布说明

## v1.6.16（当前）

> 播放器控件交互优化版：桌面控件参照手机端重排、双端锁屏与音量体验统一、控件去重、片头片尾整剧自动跳过、发布链路与文档校正。

### 桌面端控件重排

- 默认按钮去掉常驻灰色圆底（`glassCircle`），改为默认透明、仅 hover 时淡显圆形高亮。
- 中央播放/暂停按钮改为手机端同款半透明圆形按钮，且**仅在暂停/未播放时显示**；播放中完全隐藏，不再遮挡画面与字幕。
- 进度条轨道变细、去掉蓝色强光晕，把手缩小并在 hover / 拖拽时放大。
- 底部栏重构为 `LayoutBuilder` 单行响应式布局：以播放器自身宽度判断 `compact (<720)` / `narrow (<420)`，窄窗口自动折叠桌面专属入口，避免溢出裁切。
- 新增「更多」面板 `_buildMoreMenu`，收纳倍速、音量增强、宽屏、网页全屏、窗口置顶；面板宽度随播放器宽度收敛，面板打开时暂停控件自动隐藏计时。
- 顶部快捷区改为画面**右侧居中的锁屏控件**，窗口置顶移入「更多」。

### 锁屏与音量（双端）

- 桌面/移动端锁屏图标统一放在画面右侧居中、**无背景填充**；点击锁定后立即隐藏全部控件并屏蔽手势与快捷键，桌面端支持 `ESC` 解锁，并弹出状态提示。
- 移动端 `_buildRightOverlay()` 改为始终调用，非全屏也有锁屏控件；锁定时通过 `onControlsVisibilityChanged` 同步外部状态，并用 `PopScope` 阻止误返回，SnackBar 提示「已锁定/解锁屏幕」。
- 桌面端新增独立音量按钮（hover 展开竖向滑块、点击静音/恢复），不再需要点开菜单才能调音量。
- 桌面端新增 `Listener.onPointerSignal` 鼠标滚轮调音量（`PointerScrollEvent`，每次 ±5），并弹出轻量 `_buildVolumeHud` 提示条；新增 `package:flutter/gestures.dart` 导入。
- 移除「更多」面板中与底部栏重复的音量滑块和片头片尾入口。

### 片头/片尾跳过

- 设置按 `source + id`（整部剧）维度保存于 `UserDataService`，`getSkipPoints` / `saveSkipPoints` 已非单集维度；切换分集或换源自动 `_loadSkipPoints()` 并 `_applySkipPoints()`。
- `VideoPlayerWidget.setSkipPoints` 配合进度监听实现片头自动 seek 到结束点、片尾自动触发 `onOutroReached` 下一集。
- 菜单文案明确「设置按本剧保存，对本剧所有分集生效并自动跳过」；移动端 subtitle 同步为「本剧所有集自动跳过 / 自动跳下一集」。
- **限制说明**：当前数据源不提供每集片头/片尾时间点或章节元数据，无法全自动识别片头片尾；需服务端标记、客户端内容指纹分析或自建片头库。详见 README「关于自动跳过片头片尾」。

### 「更多」蓝色提示点

- 双端改为 `_showMoreBadge` + `_moreBadgeTimer`：仅在倍速/音量增强等设置变更后短暂显示约 2 秒，不再因当前值不为 1.0 而长期常驻。

### 发布链路与文档

- 修正 `README.md` 中「自动生成四个平台安装包」与实际构建矩阵（android / macos / windows-x64 三个作业）不一致的问题，补充产物表、Android 签名 Secrets 要求与 iOS 本地构建说明。
- 修正 `.github/workflows/build.yml` 头注释「无需任何 secrets」：Android 发布签名作业实际依赖 4 个 Secrets。
- 修复发布链路缺陷：`release` 作业改为 `if: always() && startsWith(github.ref, 'refs/tags/')`，并新增产物覆盖检查（`Check platform coverage`）；单个平台构建失败不再导致其余平台产物无法发布。
- 本次 v1.6.16 的 `Build macos` 作业连续两次因 GitHub macOS 运行器排队超时被取消（各约 15 分钟），`Create Release` 被跳过；已通过 GitHub API 用已成功的 android / windows-x64 产物补发 Release，macOS 安装包待运行器恢复后补发。

### 版本

- `pubspec.yaml`: `1.6.16+2166`
- Git tag: `v1.6.16`（推送后由 GitHub Actions `Build Nexus` 构建三端安装包并发布 Release）

### 校验说明

- `flutter analyze`（Flutter 3.35.3 / Dart 3.9.2）：**0 error**；剩余 216 条 warning/info 均为项目既有历史项（未使用图标常量、`prefer_const_constructors`、`avoid_print` 等），并顺手修正了改动文件内 2 条 `curly_braces_in_flow_control_structures`。
- `dart format` 已格式化 `pc_player_controls.dart` 与 `mobile_player_controls.dart`，复查 `--output=none --set-exit-if-changed` 通过（0 changed）。
- 通过 Flutter Web harness + Edge headless / CDP 生成真实 Flutter 渲染截图，验证常规态、更多面板、锁屏态与窄窗口布局。
- 本机 Windows 原生 exe 构建仍受环境限制（VS 2022 C++ 工作负载、开发者模式/符号链接、`reg.EXE` 安全策略），由云端 Windows 作业产出。

---

## v1.6.13（历史）

> 播放器交互重构版：三端统一加载动画、电脑端按 B 站风格重排控件与页面、控件去重整合、自动更新完善。

### 加载体验
- 新增 `lib/widgets/nexus_loading_view.dart`（旋转渐变环 + 呼吸徽标 + NEXUS 渐变字 + 阶段进度条 + 文案）。
- 「正在获取视频源」与「视频加载中」在 PC / 平板 / 手机三端共用同一套 Nexus 品牌加载动画；`switch_loading_overlay.dart`、页面加载层、PC/移动端控件内加载视图全部复用该组件。

### 电脑端播放器
- 移除投屏控件（cast 按钮、DLNA 弹窗入口与回调透传）；手机/平板端投屏功能保持不变。
- 其余控件参照 B 站布局：进度条独立一行；控件行左组 播放/上一集/下一集/时间，中部 音量/音量增强，右组 倍速/宽屏/网页全屏/全屏；全屏时顶部显示视频标题。
- 播放页重新排版为单栏：播放器在上（16:9，常规限高 68%）、信息区在下，移除右侧栏；播放器内嵌布局树，不再用绝对定位覆盖内容，消除显示错位。宽屏模式隐藏下方信息区并让播放器占满可用高度。
- 顶栏移除「首页 / 影视 / 动漫 / 综艺 / 直播」导航文字与右侧头像。

### 控件分配去重（按原项目分区 + 新界面样式）
- 顶部快捷区：仅「片头/片尾设置 + 窗口置顶」；控件栏不再重复出现「设置」按钮。
- 倍速、音量、音量增强各自独立菜单；详情面板海报改为上下分布（保留能力供各端复用）。
- 手机端沿用原项目控件排版：所有控件入口固定在同一位置，窄屏只统一压缩尺寸、隐藏总时长并补底部安全区，不再随屏宽收起或转移入口；修正 `bottom: -6` 与 Flex 溢出导致的控件栏显示不全。

### 自动更新
- `version_service.dart` 增加「启动时自动检查」「自动下载安装包」开关与 `autoCheckAndDownload()`；
- `home_screen.dart` 启动后台检查；`update_dialog.dart` 提供开关与下载进度。

### 设计稿 / 测试页
- `designs/nexus_player_design.html`：三端切换、可添加视频源（URL / 本地文件 / 示例）、真实播放与控件交互、加载动画三端对比、自动更新演示、需求对照清单、布局标注。

## 版本
- `pubspec.yaml`: `1.6.13+2163`
- Git tag: `v1.6.13`（推送后由 GitHub Actions 构建四平台安装包并发布 Release）

## 校验说明
- 本项目所在环境无 Dart/Flutter SDK，未执行 `flutter analyze`；已做结构校验：改动文件括号平衡、关键回调链路完整、设计稿 JS 语法与 DOM id 无缺失/重复、无投屏/右侧栏/重复设置入口残留。
