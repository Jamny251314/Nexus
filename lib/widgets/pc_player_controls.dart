import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'dlna_device_dialog.dart';
import '../theme/nexus_theme.dart';
import '../services/desktop_window_service.dart';
import 'package:flutter_svg/flutter_svg.dart';

// SVG 图标常量（与 player_mobile_final.html 原型保持一致）
class _PlayerIcons {
  static const String back =
      '<svg viewBox="0 0 24 24"><path d="M19 12H5M12 19l-7-7 7-7"/></svg>';
  static const String play =
      '<svg viewBox="0 0 24 24"><polygon points="5,3 19,12 5,21"/></svg>';
  static const String pause =
      '<svg viewBox="0 0 24 24"><rect x="6" y="4" width="4" height="16"/><rect x="14" y="4" width="4" height="16"/></svg>';
  static const String prev =
      '<svg viewBox="0 0 24 24"><polygon points="13,19 13,5 7,12"/></svg>';
  static const String next =
      '<svg viewBox="0 0 24 24"><polygon points="11,19 11,5 17,12"/></svg>';
  static const String favorite =
      '<svg viewBox="0 0 24 24"><path d="M20.84,4.61a5.5,5.5,0,0,0-7.78,0L12,5.65l-1.06-1.04A5.5,5.5,0,0,0,3.16,4.61a5.52,5.52,0,0,0,0,7.78l9,8.83,9-8.83A5.52,5.52,0,0,0,20.84,4.61Z"/></svg>';
  static const String lock =
      '<svg viewBox="0 0 24 24"><path d="M18 9a3 3 0 0 0-3-3h-2a3 3 0 0 0-3 3v3H9a3 3 0 0 0-3 3v12a3 3 0 0 0 3 3h12a3 3 0 0 0 3-3v-12a3 3 0 0 0-3-3z"/></svg>';
  static const String lockOpen =
      '<svg viewBox="0 0 24 24"><path d="M18 9a3 3 0 0 0-3-3H9a3 3 0 0 0-3 3v3H9a3 3 0 0 0-3 3v12a3 3 0 0 0 3 3h12a3 3 0 0 0 3-3v-12a3 3 0 0 0-3-3z"/></svg>';
  static const String fullscreen =
      '<svg viewBox="0 0 24 24"><path d="M5 19H19V5M12 3L5 3v7l7-7M12 21l7-7v-7l-7 7"/></svg>';
  static const String fullscreenExit =
      '<svg viewBox="0 0 24 24"><path d="M5 5h14v14H5zM8 19l7-7-7-7"/></svg>';
  static const String cast =
      '<svg viewBox="0 0 24 24"><path d="M1 21h10V11H1zM21 3H3v18h18V3z"/></svg>';
  static const String volumeOff =
      '<svg viewBox="0 0 24 24"><path d="M16.5 12c0-1.77-1.02-3.29-2.5-4.03v-2.21c2.89.86 5 3.54 5 6.74s-2.11 5.88-5 6.74v2.21c2.48-.74 4.5-2.26 4.5-4.55zM3.5 18c0 .83-.17 1.64-.31 2.41v-4.81c.14-.77.31-1.58.31-2.41s-.17-1.64-.31-2.41v-4.39c0-2.01-.7-3.84-1.8-5.19v-1.95c2.04-.91 3.99-2.11 5.99-3.23V4.5c-2.66-.97-5.48-.54-7.84 2.28v8.91C1.96 15.28 2.47 16.48 3.5 18z"/></svg>';
  static const String volumeDown =
      '<svg viewBox="0 0 24 24"><path d="M3.5 18c0 .83-.17 1.64-.31 2.41v-4.81c.14-.77.31-1.58.31-2.41s-.17-1.64-.31-2.41v-4.39c0-2.01-.7-3.84-1.8-5.19v-1.95c2.04-.91 3.99-2.11 5.99-3.23V4.5c-2.66-.97-5.48-.54-7.84 2.28v8.91C1.96 15.28 2.47 16.48 3.5 18zM5 14c1.11-.93 2-2.19 2-3.64s-.89-2.71-2-3.64V14zM15.54 5.01c-.46-.04-.91-.07-1.37-.07C9.76 4.94 7 7.69 7 12.5s2.76 7.56 6.17 7.56c.46 0 .91-.03 1.37-.07.46-1.59.7-3.26.7-4.99s-.24-3.4-.7-4.99z"/></svg>';
  static const String volumeUp =
      '<svg viewBox="0 0 24 24"><path d="M3.5 18c0 .83-.17 1.64-.31 2.41v-4.81c.14-.77.31-1.58.31-2.41s-.17-1.64-.31-2.41v-4.39c0-2.01-.7-3.84-1.8-5.19v-1.95c2.04-.91 3.99-2.11 5.99-3.23V4.5c-2.66-.97-5.48-.54-7.84 2.28v8.91C1.96 15.28 2.47 16.48 3.5 18zM5 14c1.11-.93 2-2.19 2-3.64s-.89-2.71-2-3.64V14zM15.54 19.01c-.46 1.59-.7 3.26-.7 4.99s.24 3.4.7 4.99c.46.04.91.07 1.37.07C12.24 19.56 9.5 16.81 9.5 13s2.76-6.56 6.17-6.56c.46 0 .91.03 1.37.07.46 1.73.7 3.4.7 4.99z"/></svg>';
  static const String brightness =
      '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="3"/><path d="M12 7v2M12 15v2M7 12h2M15 12h2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M4.93 19.07l1.41-1.41M17.66 6.34l1.41-1.41"/></svg>';
  static const String more =
      '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="1"/><circle cx="12" cy="5" r="1"/><circle cx="12" cy="19" r="1"/></svg>';
  static const String pip =
      '<svg viewBox="0 0 24 24"><path d="M5 7c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h2v-2H5V9zM19 21c-1.1 0-2-.9-2-2v-2h2v2h2V9h-2V7h2V5c0-1.1-.9-2-2-2h-2v2h2zM9 14c0 .55-.45 1-1 1H4c-.55 0-1-.45-1-1s.45-1 1-1h4c.55 0 1 .45 1 1s-.45 1-1 1M19 14c0 .55-.45 1-1 1h-4c-.55 0-1-.45-1-1s.45-1 1-1h4c.55 0 1 .45 1 1s-.45 1-1 1"/></svg>';
  static const String skipEnd =
      '<svg viewBox="0 0 24 24"><path d="M13 3L1 12l12 9V3z"/></svg>';
  static const String skipStart =
      '<svg viewBox="0 0 24 24"><path d="M11 21L23 12l-12-9v18z"/></svg>';
  static const String clear =
      '<svg viewBox="0 0 24 24"><path d="M3 12a9 9 0 0 0 9 9m9-9a9 9 0 0 0-9-9"/><path d="M12 3a9 9 0 0 1 9 9m9-9a9 9 0 0 1-9 9"/></svg>';
}

class _SvgIcon extends StatelessWidget {
  final String svgString;
  final double size;
  final Color color;

  const _SvgIcon({
    required this.svgString,
    this.size = 18,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      svgString,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// 动态图标：根据状态返回 SVG 字符串
class _PlayerIcon {
  static String volume(double level) {
    if (level == 0) return _PlayerIcons.volumeOff;
    if (level < 50) return _PlayerIcons.volumeDown;
    return _PlayerIcons.volumeUp;
  }

  static String fullscreen(bool isFs) => isFs ? _PlayerIcons.fullscreenExit : _PlayerIcons.fullscreen;

  static String lock(bool isLocked) => isLocked ? _PlayerIcons.lock : _PlayerIcons.lockOpen;

  static String pause(bool isPlaying) => isPlaying ? _PlayerIcons.pause : _PlayerIcons.play;

  static String speedIcon() => _PlayerIcons.more;
}

  final Widget child;
  final VoidCallback onTap;
  final EdgeInsets padding;

  const HoverButton({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(8),
  });

  @override
  State<HoverButton> createState() => _HoverButtonState();
}

class _HoverButtonState extends State<HoverButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: widget.padding,
          decoration: NexusTheme.glassCircle(hovered: _isHovering),
          child: AnimatedScale(
            scale: _isHovering ? 1.08 : 1.0,
            duration: const Duration(milliseconds: 150),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// 带 hover 效果的按钮组件
class HoverButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final EdgeInsets padding;

  const HoverButton({
    super.key,
    required this.child,
    required this.onTap,
    this.padding = const EdgeInsets.all(8),
  });

  @override
  State<HoverButton> createState() => _HoverButtonState();
}

class _HoverButtonState extends State<HoverButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: widget.padding,
          decoration: NexusTheme.glassCircle(hovered: _isHovering),
          child: AnimatedScale(
            scale: _isHovering ? 1.08 : 1.0,
            duration: const Duration(milliseconds: 150),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class PCPlayerControls extends StatefulWidget {
  final VideoState state;
  final Player player;
  final VoidCallback? onBackPressed;
  final VoidCallback? onNextEpisode;
  final VoidCallback? onPause;
  /// 用户主动 seek 的登记回调（融合版，避免被广告回退检测误判）
  final void Function(Duration position)? onUserSeek;
  /// 片头/片尾跳过设置入口（融合版）
  final VoidCallback? onSetIntroEnd;
  final VoidCallback? onSetOutroStart;
  final VoidCallback? onClearSkipPoints;
  final String videoUrl;
  final bool isLastEpisode;
  final bool isLoadingVideo;
  final Function(dynamic)? onCastStarted;
  final String? videoTitle;
  final int? currentEpisodeIndex;
  final int? totalEpisodes;
  final String? sourceName;
  final Function(bool isFullscreen)? onDLNAButtonPressed;
  final Function(bool isWebFullscreen)? onWebFullscreenChanged;
  final Function(VoidCallback)? onExitWebFullscreenCallbackReady;
  final VoidCallback? onExitFullScreen;
  final bool live;
  final ValueNotifier<double> playbackSpeedListenable;
  final Future<void> Function(double speed) onSetSpeed;
  /// 音量增强倍率（1.0~3.0）
  final double volumeBoost;
  final Future<void> Function(double boost) onSetVolumeBoost;
  /// 基础音量（0~100）
  final double baseVolume;
  final Future<void> Function(double volume) onSetBaseVolume;

  const PCPlayerControls({
    super.key,
    required this.state,
    required this.player,
    this.onBackPressed,
    this.onNextEpisode,
    this.onPause,
    this.onUserSeek,
    this.onSetIntroEnd,
    this.onSetOutroStart,
    this.onClearSkipPoints,
    required this.videoUrl,
    this.isLastEpisode = false,
    this.isLoadingVideo = false,
    this.onCastStarted,
    this.videoTitle,
    this.currentEpisodeIndex,
    this.totalEpisodes,
    this.sourceName,
    this.onDLNAButtonPressed,
    this.onWebFullscreenChanged,
    this.onExitWebFullscreenCallbackReady,
    this.onExitFullScreen,
    this.live = false,
    required this.playbackSpeedListenable,
    required this.onSetSpeed,
    this.volumeBoost = 1.0,
    required this.onSetVolumeBoost,
    this.baseVolume = 100.0,
    required this.onSetBaseVolume,
  });

  @override
  State<PCPlayerControls> createState() => _PCPlayerControlsState();
}

class _PCPlayerControlsState extends State<PCPlayerControls> {
  Timer? _hideTimer;
  bool _controlsVisible = true;
  Size? _screenSize;
  Duration? _dragPosition;
  bool _isSeekingViaSwipe = false;
  double _swipeStartX = 0;
  Duration _swipeStartPosition = Duration.zero;
  StreamSubscription? _playingSubscription;
  StreamSubscription? _positionSubscription;
  bool _isFullscreen = false;
  bool _isWebFullscreen = false;
  bool _showSpeedMenu = false;
  final GlobalKey _speedButtonKey = GlobalKey();
  bool _isHoveringSpeedButton = false;
  bool _isHoveringSpeedMenu = false;
  bool _showVolumeMenu = false;
  final GlobalKey _volumeButtonKey = GlobalKey();
  bool _isHoveringVolumeButton = false;
  bool _isHoveringVolumeMenu = false;
  double _volumeBeforeMute = 1.0;
  Timer? _volumeMenuHideTimer;
  final FocusNode _focusNode = FocusNode();
  bool _alwaysOnTop = false;

  // 全局快捷键：焦点被画面或按钮抢走时，空格键仍然可以控制播放/暂停
  late final bool Function(KeyEvent event) _globalKeyHandler = _handleGlobalKey;

  bool _showBoostMenu = false;
  final GlobalKey _boostButtonKey = GlobalKey();
  bool _isHoveringBoostButton = false;
  bool _isHoveringBoostMenu = false;
  Timer? _boostMenuHideTimer;

  @override
  void initState() {
    super.initState();
    _setupPlayerListeners();
    // 注册退出网页全屏的回调
    widget.onExitWebFullscreenCallbackReady?.call(exitWebFullscreen);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _forceStartHideTimer();
        // 请求焦点以接收键盘事件
        _focusNode.requestFocus();
      }
    });
    HardwareKeyboard.instance.addHandler(_globalKeyHandler);
    DesktopWindowService.getAlwaysOnTop().then((value) {
      if (mounted && value != _alwaysOnTop) {
        setState(() => _alwaysOnTop = value);
      }
    });
  }

  void _setupPlayerListeners() {
    _playingSubscription = widget.player.stream.playing.listen((playing) {
      if (!mounted) return;

      if (playing) {
        if (_controlsVisible) {
          _startHideTimer();
        }
      } else {
        _hideTimer?.cancel();
        if (!_controlsVisible) {
          setState(() {
            _controlsVisible = true;
          });
        }
      }
    });

    // 监听播放位置变化，实时更新进度指示器
    _positionSubscription = widget.player.stream.position.listen((_) {
      if (mounted && _controlsVisible && !_isSeekingViaSwipe) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _screenSize = MediaQuery.of(context).size;
  }

  @override
  void didUpdateWidget(PCPlayerControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 当 widget 更新时，尝试同步全屏状态
    // 使用 try-catch 避免在不安全的时机访问 InheritedWidget
    try {
      final actualFullscreen = widget.state.isFullscreen();
      if (_isFullscreen != actualFullscreen) {
        // 检测到从全屏退出
        if (_isFullscreen && !actualFullscreen) {
          widget.onExitFullScreen?.call();
        }
        setState(() {
          _isFullscreen = actualFullscreen;
        });
      }
    } catch (e) {
      // 如果无法安全获取状态，保持当前状态不变
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _volumeMenuHideTimer?.cancel();
    _boostMenuHideTimer?.cancel();
    _playingSubscription?.cancel();
    _positionSubscription?.cancel();
    HardwareKeyboard.instance.removeHandler(_globalKeyHandler);
    _focusNode.dispose();
    super.dispose();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    // 如果倍速菜单或音量菜单正在显示或鼠标悬停在按钮/菜单上，不启动隐藏定时器
    if (_showSpeedMenu ||
        _isHoveringSpeedButton ||
        _isHoveringSpeedMenu ||
        _showVolumeMenu ||
        _isHoveringVolumeButton ||
        _isHoveringVolumeMenu) {
      return;
    }
    if (widget.player.state.playing) {
      _hideTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _controlsVisible = false;
          });
        }
      });
    }
  }

  void _forceStartHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _controlsVisible = false;
        });
      }
    });
  }

  void _onUserInteraction() {
    setState(() {
      _controlsVisible = true;
    });
    _startHideTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _showVolumeMenuTemporarily() {
    // 取消之前的定时器
    _volumeMenuHideTimer?.cancel();

    // 显示音量条
    setState(() {
      _showVolumeMenu = true;
    });

    // 1秒后自动隐藏
    _volumeMenuHideTimer = Timer(const Duration(seconds: 1), () {
      if (mounted && !_isHoveringVolumeButton && !_isHoveringVolumeMenu) {
        setState(() {
          _showVolumeMenu = false;
        });
      }
    });
  }

  void _onBlankAreaTap() {
    // live 模式下不响应空白区域点击
    if (widget.live) {
      return;
    }
    // 单击空白区域切换播放/暂停
    if (widget.player.state.playing) {
      widget.player.pause();
      widget.onPause?.call();
    } else {
      widget.player.play();
    }
    setState(() {});
  }

  void _onBlankAreaDoubleTap() {
    // 双击空白区域切换全屏
    // 如果在网页全屏模式，先切换到真全屏
    if (_isWebFullscreen && !_isFullscreen) {
      _toggleWebFullscreen();
    }
    _toggleFullscreen();
  }

  void _onSeekStart() {
    if (!mounted) return;
    setState(() {
      _controlsVisible = true;
      _dragPosition = null;
    });
    _hideTimer?.cancel();
    _startHideTimer();
  }

  void _onSeekEnd() {
    setState(() {
      _dragPosition = null;
    });
    _startHideTimer();
  }

  void _onSwipeStart(DragStartDetails details) {
    if (!mounted || widget.live) return;

    setState(() {
      _isSeekingViaSwipe = true;
      _swipeStartX = details.globalPosition.dx;
      _swipeStartPosition = widget.player.state.position;
      _controlsVisible = true;
    });

    _hideTimer?.cancel();
  }

  void _onSwipeUpdate(DragUpdateDetails details) {
    if (!mounted || !_isSeekingViaSwipe || _screenSize == null || widget.live) return;

    final screenWidth = _screenSize!.width;
    final swipeDistance = details.globalPosition.dx - _swipeStartX;
    final swipeRatio = swipeDistance / (screenWidth * 0.5);
    final duration = widget.player.state.duration;

    final targetPosition = _swipeStartPosition +
        Duration(
            milliseconds: (duration.inMilliseconds * swipeRatio * 0.1).round());
    final clampedPosition = Duration(
        milliseconds:
            targetPosition.inMilliseconds.clamp(0, duration.inMilliseconds));

    setState(() {
      _dragPosition = clampedPosition;
    });
  }

  void _onSwipeEnd(DragEndDetails details) {
    if (!mounted || !_isSeekingViaSwipe || widget.live) return;

    if (_dragPosition != null) {
      widget.onUserSeek?.call(_dragPosition!);
      widget.player.seek(_dragPosition!);
    }

    setState(() {
      _isSeekingViaSwipe = false;
      _dragPosition = null;
    });

    _startHideTimer();
  }

  void _toggleFullscreen() {
    // 实时读取状态，避免本地缓存与真实全屏状态不同步导致无法退出
    final nativeFullscreen = widget.state.isFullscreen();
    if (nativeFullscreen || _isFullscreen) {
      widget.state.exitFullscreen();
      // 退出全屏后通知父页面恢复窗口（标题栏/最大最小化按钮）
      widget.onExitFullScreen?.call();
      // 重新申请焦点，保证后续快捷键仍可用
      _focusNode.requestFocus();
    } else {
      widget.state.enterFullscreen();
      // 进入全屏后延迟重新申请焦点
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  void _toggleWebFullscreen() {
    final wasWebFullscreen = _isWebFullscreen;
    setState(() {
      _isWebFullscreen = !_isWebFullscreen;
    });
    // 通知父组件网页全屏状态变化
    widget.onWebFullscreenChanged?.call(_isWebFullscreen);
    // 如果从网页全屏退出，触发回调
    if (wasWebFullscreen && !_isWebFullscreen) {
      widget.onExitFullScreen?.call();
    }
    _onUserInteraction();
  }

  /// 退出网页全屏（公开方法，供外部调用）
  void exitWebFullscreen() {
    if (_isWebFullscreen) {
      setState(() {
        _isWebFullscreen = false;
      });
      // 通知父组件网页全屏状态变化
      widget.onWebFullscreenChanged?.call(false);
      // 触发退出全屏回调
      widget.onExitFullScreen?.call();
      _onUserInteraction();
    }
  }

  Future<void> _showDLNADialog() async {
    if (widget.player.state.playing) {
      if (!widget.live) {
        widget.player.pause();
      }
      widget.onPause?.call();
    }

    // 如果在全屏状态，通知父组件并退出全屏
    if (_isFullscreen) {
      widget.onDLNAButtonPressed?.call(true);
      _toggleFullscreen();
    } else {
      // 非全屏状态，直接显示对话框
      await _showDLNADialogInternal();
    }
  }

  Future<void> _showDLNADialogInternal() async {
    // 获取当前播放位置
    final resumePos = widget.player.state.position;

    if (mounted) {
      await showDialog(
        context: context,
        builder: (context) => DLNADeviceDialog(
          currentUrl: widget.videoUrl,
          resumePosition: resumePos,
          videoTitle: widget.videoTitle,
          currentEpisodeIndex: widget.currentEpisodeIndex,
          totalEpisodes: widget.totalEpisodes,
          sourceName: widget.sourceName,
          onCastStarted: widget.onCastStarted,
        ),
      );
    }
  }

  // 处理键盘事件
  /// 全局空格键处理：播放器 Focus 失焦时仍能播放/暂停
  bool _handleGlobalKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey != LogicalKeyboardKey.space) return false;
    // 空格键由全局监听器统一处理，不依赖播放器是否持有焦点
    // 菜单弹出时不响应空格键
    if (_showSpeedMenu || _showVolumeMenu || _showBoostMenu) return false;
    // 输入框获得焦点时不拦截空格
    final focusWidget = FocusManager.instance.primaryFocus?.context?.widget;
    if (focusWidget is EditableText) {
      return false;
    }
    // 当前页面不是最上层路由时不响应全局快捷键
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent == false) {
      return false;
    }
    _togglePlayPause();
    return true;
  }

  void _togglePlayPause() {
    _onUserInteraction();
    if (widget.player.state.playing) {
      widget.player.pause();
      widget.onPause?.call();
    } else {
      widget.player.play();
    }
    if (mounted) setState(() {});
  }

  /// 切换窗口置顶（画中画式小窗）
  Future<void> _toggleAlwaysOnTop() async {
    _onUserInteraction();
    final next = !_alwaysOnTop;
    final ok = await DesktopWindowService.setAlwaysOnTop(next);
    if (!mounted) return;
    if (ok) {
      setState(() => _alwaysOnTop = next);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    // 只处理按键按下事件
    if (event is KeyDownEvent) {
      // ESC 键退出全屏（真全屏 / 网页全屏都支持，并实时查询状态避免焦点不同步）
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        final nativeFullscreen = widget.state.isFullscreen();
        if (nativeFullscreen) {
          widget.state.exitFullscreen();
          widget.onExitFullScreen?.call();
          return KeyEventResult.handled;
        }
        if (_isWebFullscreen) {
          _toggleWebFullscreen();
          return KeyEventResult.handled;
        }
        // 直播等场景下若本地状态未同步，仍尝试退出网页全屏
        if (!widget.live) {
          return KeyEventResult.ignored;
        }
      }
      // F 键切换全屏
      else if (event.logicalKey == LogicalKeyboardKey.keyF) {
        if (_isWebFullscreen) {
          _toggleWebFullscreen();
          return KeyEventResult.handled;
        }
        _toggleFullscreen();
        return KeyEventResult.handled;
      }
      // 左方向键快退 10 秒
      else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        final currentPosition = widget.player.state.position;
        final newPosition = currentPosition - const Duration(seconds: 10);
        final clampedPosition = Duration(
          milliseconds: newPosition.inMilliseconds
              .clamp(0, widget.player.state.duration.inMilliseconds),
        );
        widget.onUserSeek?.call(clampedPosition);
        widget.player.seek(clampedPosition);
        // 显示控制栏
        _onUserInteraction();
        return KeyEventResult.handled;
      }
      // 右方向键快进 10 秒
      else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        final currentPosition = widget.player.state.position;
        final duration = widget.player.state.duration;
        final newPosition = currentPosition + const Duration(seconds: 10);
        final clampedPosition = Duration(
          milliseconds:
              newPosition.inMilliseconds.clamp(0, duration.inMilliseconds),
        );
        widget.onUserSeek?.call(clampedPosition);
        widget.player.seek(clampedPosition);
        // 显示控制栏
        _onUserInteraction();
        return KeyEventResult.handled;
      }
      // 上方向键增加音量 10%
      else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        final newVolume = (widget.baseVolume + 10).clamp(0.0, 100.0);
        widget.onSetBaseVolume(newVolume);
        // 显示控制栏和音量条
        _onUserInteraction();
        _showVolumeMenuTemporarily();
        return KeyEventResult.handled;
      }
      // 下方向键减少音量 10%
      else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        final newVolume = (widget.baseVolume - 10).clamp(0.0, 100.0);
        widget.onSetBaseVolume(newVolume);
        // 显示控制栏和音量条
        _onUserInteraction();
        _showVolumeMenuTemporarily();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    // 如果正在加载视频，只显示加载界面
    if (widget.isLoadingVideo) {
      return Container(
        color: const Color(0xB3000000),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            decoration: NexusTheme.glassCard(radius: NexusTheme.radiusLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 38,
                  height: 38,
                  child: CircularProgressIndicator(
                    strokeWidth: 3.5,
                    valueColor: AlwaysStoppedAnimation<Color>(NexusTheme.accent),
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  '正在加载',
                  style: TextStyle(color: Colors.white, fontSize: 14, letterSpacing: 1.2),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // 使用网页全屏或真全屏的样式
    final effectiveFullscreen = _isWebFullscreen || _isFullscreen;

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: MouseRegion(
        cursor: (effectiveFullscreen && !_controlsVisible)
            ? SystemMouseCursors.none
            : SystemMouseCursors.basic,
        onEnter: (_) {
          // 鼠标进入时显示控制栏并启动隐藏定时器
          if (!_controlsVisible) {
            setState(() {
              _controlsVisible = true;
            });
          }
          _startHideTimer();
        },
        onHover: (_) {
          // 鼠标移动时重置隐藏定时器
          if (!_controlsVisible) {
            setState(() {
              _controlsVisible = true;
            });
          }
          _startHideTimer();
        },
        onExit: (_) {
          // 鼠标移出时立即隐藏控制栏，但如果菜单正在显示或鼠标在按钮/菜单上则不隐藏
          _hideTimer?.cancel();
          if (_controlsVisible &&
              !_showSpeedMenu &&
              !_isHoveringSpeedButton &&
              !_isHoveringSpeedMenu &&
              !_showVolumeMenu &&
              !_isHoveringVolumeButton &&
              !_isHoveringVolumeMenu) {
            setState(() {
              _controlsVisible = false;
            });
          }
        },
        child: Stack(
          children: [
            // 背景层 - 处理滑动手势
            Positioned.fill(
              child: GestureDetector(
                onHorizontalDragStart: _onSwipeStart,
                onHorizontalDragUpdate: _onSwipeUpdate,
                onHorizontalDragEnd: _onSwipeEnd,
                onTap: _onBlankAreaTap,
                onDoubleTap: _onBlankAreaDoubleTap,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  color: Colors.transparent,
                ),
              ),
            ),
            // 顶部渐变背景 - 从上往下（半透明黑色到完全透明）
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  child: Container(
                    height: effectiveFullscreen ? 120 : 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.6),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 底部渐变背景 - 从下往上（半透明黑色到完全透明）
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  child: Container(
                    height: effectiveFullscreen ? 140 : 100,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.6),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 顶部返回按钮
            Positioned(
              top: effectiveFullscreen ? 8 : 4,
              left: effectiveFullscreen ? 16.0 : 8.0,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: HoverButton(
                    onTap: () async {
                      _onUserInteraction();
                      if (_isFullscreen) {
                        _toggleFullscreen();
                      } else if (_isWebFullscreen) {
                        _toggleWebFullscreen();
                      } else {
                        widget.onBackPressed?.call();
                      }
                    },
                    child: _SvgIcon(
                      svgString: _PlayerIcons.back,
                      color: Colors.white,
                      size: effectiveFullscreen ? 24 : 20,
                    ),
                  ),
                ),
              ),
            ),
            // 顶部投屏按钮
            Positioned(
              top: effectiveFullscreen ? 8 : 4,
              right: effectiveFullscreen ? 16.0 : 8.0,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 片头/片尾设置移到顶部，缓解底部按键拥挤
                      if (!widget.live)
                        HoverButton(
                          padding: const EdgeInsets.all(6),
                          onTap: () {
                            _onUserInteraction();
                            _showSkipPointsMenu();
                          },
                          child: Tooltip(
                            message: '片头/片尾设置',
                            child: _SvgIcon(
                              svgString: _PlayerIcons.skipEnd,
                              color: Colors.white,
                              size: effectiveFullscreen ? 22 : 18,
                            ),
                          ),
                      // 窗口置顶：方便边看视频边操作其它窗口
                      if (DesktopWindowService.isSupported)
                        HoverButton(
                          padding: const EdgeInsets.all(6),
                          onTap: _toggleAlwaysOnTop,
                          child: Tooltip(
                            message: _alwaysOnTop ? '取消窗口置顶' : '窗口置顶',
                            child: _SvgIcon(
                              svgString: _alwaysOnTop ? _PlayerIcons.lock : _PlayerIcons.lockOpen,
                              color: _alwaysOnTop ? NexusTheme.accent : Colors.white,
                              size: effectiveFullscreen ? 22 : 18,
                            ),
                          ),
                        ),
                      HoverButton(
                        padding: const EdgeInsets.all(6),
                        onTap: () async {
                          _onUserInteraction();
                          await _showDLNADialog();
                        },
                        child: _SvgIcon(
                          svgString: _PlayerIcons.cast,
                          color: Colors.white,
                          size: effectiveFullscreen ? 24 : 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // 中央播放/暂停按钮 - 暂停时始终显示
            Positioned.fill(
              child: Center(
                child: AnimatedOpacity(
                  opacity: (!widget.player.state.playing || _controlsVisible)
                      ? 1.0
                      : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: widget.player.state.playing && !_controlsVisible,
                    child: _CenterPlayButton(
                      isPlaying: widget.player.state.playing,
                      isFullscreen: effectiveFullscreen,
                      onTap: () {
                        _onUserInteraction();
                        if (widget.player.state.playing) {
                          widget.player.pause();
                          widget.onPause?.call();
                        } else {
                          widget.player.play();
                        }
                      },
                    ),
                  ),
                ),
              ),
            ),
            // 进度条
            Positioned(
              bottom: effectiveFullscreen ? 58.0 : 42.0,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: Container(
                    height: 24,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    child: CustomVideoProgressBar(
                      player: widget.player,
                      onUserSeek: widget.onUserSeek,
                      onDragStart: _onSeekStart,
                      onDragEnd: _onSeekEnd,
                      onDragUpdate: () {
                        if (!_controlsVisible) {
                          setState(() {
                            _controlsVisible = true;
                          });
                        }
                        _hideTimer?.cancel();
                      },
                      onPositionUpdate: (duration) {
                        setState(() {
                          _dragPosition = duration;
                        });
                      },
                      dragPosition: _dragPosition,
                      isSeekingViaSwipe: _isSeekingViaSwipe,
                      live: widget.live,
                    ),
                  ),
                ),
              ),
            ),
            // 底部控制栏
            Positioned(
              bottom: effectiveFullscreen ? 4.0 : -6.0,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                opacity: _controlsVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !_controlsVisible,
                  child: GestureDetector(
                    onTap: () {},
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: effectiveFullscreen ? 16.0 : 8.0,
                        right: effectiveFullscreen ? 16.0 : 8.0,
                        top: effectiveFullscreen ? 0.0 : 0.0,
                        bottom: effectiveFullscreen ? 8.0 : 8.0,
                      ),
                      child: Row(
                        children: [
                          HoverButton(
                            onTap: () {
                              _onUserInteraction();
                              if (widget.player.state.playing) {
                                widget.player.pause();
                                widget.onPause?.call();
                              } else {
                                widget.player.play();
                              }
                            },
                            child: _SvgIcon(
                              svgString: _PlayerIcon.pause(widget.player.state.playing),
                              color: Colors.white,
                              size: effectiveFullscreen ? 28 : 24,
                            ),
                          ),
                          if (!widget.isLastEpisode && !widget.live)
                            HoverButton(
                              onTap: () {
                                _onUserInteraction();
                                widget.onNextEpisode?.call();
                              },
                              child: _SvgIcon(
                                svgString: _PlayerIcons.next,
                                color: Colors.white,
                                size: effectiveFullscreen ? 28 : 24,
                              ),
                            ),
                          const SizedBox(width: 4),
                          MouseRegion(
                            key: _volumeButtonKey,
                            cursor: SystemMouseCursors.click,
                            onEnter: (_) {
                              setState(() {
                                _isHoveringVolumeButton = true;
                                _showVolumeMenu = true;
                                _controlsVisible = true;
                              });
                              _hideTimer?.cancel();
                            },
                            onExit: (_) {
                              setState(() {
                                _isHoveringVolumeButton = false;
                              });
                              // 延迟检查是否需要隐藏菜单
                              Future.delayed(
                                  const Duration(milliseconds: 100), () {
                                if (mounted &&
                                    !_isHoveringVolumeButton &&
                                    !_isHoveringVolumeMenu) {
                                  setState(() {
                                    _showVolumeMenu = false;
                                  });
                                  _startHideTimer();
                                }
                              });
                            },
                            child: GestureDetector(
                              onTap: () {
                                _onUserInteraction();
                                final currentVolume = widget.baseVolume;
                                if (currentVolume > 0) {
                                  // 静音
                                  _volumeBeforeMute = currentVolume;
                                  widget.onSetBaseVolume(0);
                                } else {
                                  // 恢复音量
                                  widget.onSetBaseVolume(_volumeBeforeMute);
                                }
                                setState(() {});
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: _isHoveringVolumeButton
                                    ? BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.grey
                                            .withValues(alpha: 0.5),
                                      )
                                    : null,
                                child: _SvgIcon(
                                  svgString: _PlayerIcon.volume(widget.baseVolume),
                                  color: Colors.white,
                                  size: effectiveFullscreen ? 22 : 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          // 音量增强按钮（倍率 > 1 时高亮并显示倍数）
                          MouseRegion(
                            key: _boostButtonKey,
                            cursor: SystemMouseCursors.click,
                            onEnter: (_) {
                              setState(() {
                                _isHoveringBoostButton = true;
                                _showBoostMenu = true;
                                _controlsVisible = true;
                              });
                              _boostMenuHideTimer?.cancel();
                            },
                            onExit: (_) {
                              setState(() {
                                _isHoveringBoostButton = false;
                              });
                              Future.delayed(
                                  const Duration(milliseconds: 120), () {
                                if (mounted &&
                                    !_isHoveringBoostButton &&
                                    !_isHoveringBoostMenu) {
                                  setState(() {
                                    _showBoostMenu = false;
                                  });
                                  _startHideTimer();
                                }
                              });
                            },
                            child: GestureDetector(
                              onTap: () {
                                _onUserInteraction();
                                setState(() {
                                  _showBoostMenu = !_showBoostMenu;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: widget.volumeBoost > 1.0
                                    ? BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: NexusTheme.primary
                                            .withValues(alpha: 0.35),
                                      )
                                    : null,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _SvgIcon(
                                      svgString: _PlayerIcons.more,
                                      color: widget.volumeBoost > 1.0
                                          ? NexusTheme.accent
                                          : Colors.white,
                                      size: effectiveFullscreen ? 22 : 20,
                                    ),
                                    if (widget.volumeBoost > 1.0)
                                      Positioned(
                                        right: -4,
                                        bottom: -2,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 3, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: NexusTheme.primary,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '${widget.volumeBoost.toStringAsFixed(1)}x',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (!widget.live)
                            Expanded(
                              child: _buildPositionIndicator(),
                            ),
                          if (!widget.live)
                            MouseRegion(
                              key: _speedButtonKey,
                              cursor: SystemMouseCursors.click,
                              onEnter: (_) {
                                setState(() {
                                  _isHoveringSpeedButton = true;
                                  _showSpeedMenu = true;
                                  _controlsVisible = true;
                                });
                                _hideTimer?.cancel();
                              },
                              onExit: (_) {
                                setState(() {
                                  _isHoveringSpeedButton = false;
                                });
                                // 延迟检查是否需要隐藏菜单
                                Future.delayed(const Duration(milliseconds: 100),
                                    () {
                                  if (mounted &&
                                      !_isHoveringSpeedButton &&
                                      !_isHoveringSpeedMenu) {
                                    setState(() {
                                      _showSpeedMenu = false;
                                    });
                                    _startHideTimer();
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: _isHoveringSpeedButton
                                    ? BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.grey.withValues(alpha: 0.5),
                                      )
                                    : null,
                                child: _SvgIcon(
                                  svgString: _PlayerIcons.more,
                                  color: Colors.white,
                                  size: effectiveFullscreen ? 22 : 20,
                                ),
                              ),
                            ),
                          if (widget.live) const Spacer(),
                          // 网页全屏按钮（仅在非真全屏时显示）
                          if (!_isFullscreen)
                            HoverButton(
                              onTap: () {
                                _onUserInteraction();
                                _toggleWebFullscreen();
                              },
                              child: _SvgIcon(
                                svgString: _isWebFullscreen
                                    ? _PlayerIcons.fullscreenExit
                                    : _PlayerIcons.fullscreen,
                                color: Colors.white,
                                size: effectiveFullscreen ? 28 : 24,
                              ),
                            ),
                          // 完全全屏按钮（仅在非网页全屏时显示）
                          if (!_isWebFullscreen)
                            HoverButton(
                              onTap: () {
                                _onUserInteraction();
                                _toggleFullscreen();
                              },
                              child: _SvgIcon(
                                svgString: _isFullscreen
                                    ? _PlayerIcons.fullscreenExit
                                    : _PlayerIcons.fullscreen,
                                color: Colors.white,
                                size: effectiveFullscreen ? 28 : 24,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // 倍速选择弹窗
            if (_showSpeedMenu) _buildSpeedMenu(),
            // 音量调节弹窗
            if (_showVolumeMenu) _buildVolumeMenu(),
            // 音量增强弹窗
            if (_showBoostMenu) _buildBoostMenu(),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedMenu() {
    final speeds = [0.5, 0.75, 1.0, 1.5, 2.0];
    final currentSpeed = widget.player.state.rate;

    // 获取速度按钮的位置
    final RenderBox? renderBox =
        _speedButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return const SizedBox.shrink();

    final buttonPosition = renderBox.localToGlobal(Offset.zero);
    final buttonSize = renderBox.size;

    // 根据全屏状态调整弹窗大小
    final effectiveFullscreen = _isWebFullscreen || _isFullscreen;
    final menuWidth = effectiveFullscreen ? 120.0 : 90.0;
    final itemHeight = effectiveFullscreen ? 48.0 : 36.0;
    final menuHeight = speeds.length * itemHeight;
    // 计算水平居中位置：按钮中心 - 弹框宽度的一半
    final menuLeft =
        buttonPosition.dx + (buttonSize.width / 2) - (menuWidth / 2);
    // 计算垂直位置：按钮顶部 - 弹框高度 - 间距
    final menuTop = buttonPosition.dy - menuHeight - (_isFullscreen ? 2 : 36);

    return Positioned(
      left: menuLeft,
      top: menuTop,
      child: MouseRegion(
        onEnter: (_) {
          setState(() {
            _isHoveringSpeedMenu = true;
          });
          _hideTimer?.cancel();
        },
        onExit: (_) {
          setState(() {
            _isHoveringSpeedMenu = false;
          });
          // 延迟检查是否需要隐藏菜单
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted && !_isHoveringSpeedButton && !_isHoveringSpeedMenu) {
              setState(() {
                _showSpeedMenu = false;
              });
              _startHideTimer();
            }
          });
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: menuWidth,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(effectiveFullscreen ? 8 : 6),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(effectiveFullscreen ? 8 : 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: speeds.map((speed) {
                  final isSelected = (speed - currentSpeed).abs() < 0.01;
                  return _SpeedMenuItem(
                    speed: speed,
                    isSelected: isSelected,
                    isFullscreen: effectiveFullscreen,
                    onTap: () {
                      widget.onSetSpeed(speed);
                      setState(() {
                        _showSpeedMenu = false;
                        _isHoveringSpeedMenu = false;
                      });
                      _startHideTimer();
                    },
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 音量增强倍率菜单：1x / 1.5x / 2x / 3x
  Widget _buildBoostMenu() {
    final boosts = [1.0, 1.5, 2.0, 3.0];
    final RenderBox? renderBox =
        _boostButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return const SizedBox.shrink();

    final buttonPosition = renderBox.localToGlobal(Offset.zero);
    final buttonSize = renderBox.size;
    final effectiveFullscreen = _isWebFullscreen || _isFullscreen;
    final menuWidth = effectiveFullscreen ? 96.0 : 84.0;
    final itemHeight = effectiveFullscreen ? 42.0 : 34.0;
    final headerHeight = 28.0;
    final menuHeight = headerHeight + boosts.length * itemHeight;
    final menuLeft =
        buttonPosition.dx + (buttonSize.width / 2) - (menuWidth / 2);
    final menuTop = buttonPosition.dy - menuHeight - (_isFullscreen ? 2 : 36);

    return Positioned(
      left: menuLeft,
      top: menuTop,
      child: MouseRegion(
        onEnter: (_) {
          setState(() => _isHoveringBoostMenu = true);
          _boostMenuHideTimer?.cancel();
        },
        onExit: (_) {
          setState(() => _isHoveringBoostMenu = false);
          Future.delayed(const Duration(milliseconds: 120), () {
            if (mounted && !_isHoveringBoostButton && !_isHoveringBoostMenu) {
              setState(() => _showBoostMenu = false);
              _startHideTimer();
            }
          });
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: menuWidth,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: headerHeight,
                    child: Center(
                      child: Text(
                        '音量增强',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                  ...boosts.map((boost) {
                    final selected = (boost - widget.volumeBoost).abs() < 0.01;
                    return _SpeedMenuItem(
                      speed: boost,
                      isSelected: selected,
                      isFullscreen: effectiveFullscreen,
                      label: boost == 1.0 ? '原始' : '${boost.toStringAsFixed(1)}x',
                      onTap: () {
                        widget.onSetVolumeBoost(boost);
                        setState(() => _showBoostMenu = false);
                        _startHideTimer();
                      },
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVolumeMenu() {
    final currentVolume = widget.baseVolume;

    // 获取音量按钮的位置
    final RenderBox? renderBox =
        _volumeButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return const SizedBox.shrink();

    final buttonPosition = renderBox.localToGlobal(Offset.zero);
    final buttonSize = renderBox.size;

    // 根据全屏状态调整弹窗大小 - 更高更瘦
    final effectiveFullscreen = _isWebFullscreen || _isFullscreen;
    final menuWidth = effectiveFullscreen ? 42.0 : 36.0;
    final menuHeight = effectiveFullscreen ? 200.0 : 150.0;

    // 计算水平居中位置：按钮中心 - 弹框宽度的一半
    final menuLeft =
        buttonPosition.dx + (buttonSize.width / 2) - (menuWidth / 2);
    // 计算垂直位置：按钮顶部 - 弹框高度 - 间距
    final menuTop = buttonPosition.dy - menuHeight - (_isFullscreen ? 2 : 36);

    return Positioned(
      left: menuLeft,
      top: menuTop,
      child: MouseRegion(
        onEnter: (_) {
          setState(() {
            _isHoveringVolumeMenu = true;
          });
          _hideTimer?.cancel();
        },
        onExit: (_) {
          setState(() {
            _isHoveringVolumeMenu = false;
          });
          // 延迟检查是否需要隐藏菜单
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted && !_isHoveringVolumeButton && !_isHoveringVolumeMenu) {
              setState(() {
                _showVolumeMenu = false;
              });
              _startHideTimer();
            }
          });
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: menuWidth,
            height: menuHeight,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(effectiveFullscreen ? 8 : 6),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(effectiveFullscreen ? 8 : 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 音量百分比显示
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      '${currentVolume.round()}%',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: effectiveFullscreen ? 16 : 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  // 垂直音量滑块
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8.0, horizontal: 12.0),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onVerticalDragStart: (details) {
                              final localY = details.localPosition.dy;
                              final volume =
                                  ((1 - (localY / constraints.maxHeight)) * 100)
                                      .clamp(0.0, 100.0);
                              widget.onSetBaseVolume(volume);
                              setState(() {});
                            },
                            onVerticalDragUpdate: (details) {
                              final localY = details.localPosition.dy;
                              final volume =
                                  ((1 - (localY / constraints.maxHeight)) * 100)
                                      .clamp(0.0, 100.0);
                              widget.onSetBaseVolume(volume);
                              setState(() {});
                            },
                            onTapDown: (details) {
                              final localY = details.localPosition.dy;
                              final volume =
                                  ((1 - (localY / constraints.maxHeight)) * 100)
                                      .clamp(0.0, 100.0);
                              widget.onSetBaseVolume(volume);
                              setState(() {});
                            },
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // 背景轨道
                                Container(
                                  width: effectiveFullscreen ? 5 : 4,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                        effectiveFullscreen ? 2.5 : 2),
                                    color: Colors.white.withValues(alpha: 0.3),
                                  ),
                                ),
                                // 音量指示器
                                Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    heightFactor: currentVolume / 100,
                                    child: Container(
                                      width: effectiveFullscreen ? 5 : 4,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                            effectiveFullscreen ? 2.5 : 2),
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPositionIndicator() {
    final position = _dragPosition ?? widget.player.state.position;
    final duration = widget.player.state.duration;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Text(
        '${_formatDuration(position)} / ${_formatDuration(duration)}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
        ),
      ),
    );
  }

  /// 融合版：弹出片头/片尾跳过设置（桌面端用对话框）
  Future<void> _showSkipPointsMenu() async {
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF222222),
        title: const Text('片头/片尾跳过',
            style: TextStyle(color: Colors.white, fontSize: 16)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('播放到片头结束时点「片头」，下次自动跳过',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
            SizedBox(height: 6),
            Text('播放到片尾开始时点「片尾」，下次自动跳下一集',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'clear'),
            child: const Text('清除'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'outro'),
            child: const Text('片尾'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'intro'),
            child: const Text('片头'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'intro') {
      widget.onSetIntroEnd?.call();
    } else if (action == 'outro') {
      widget.onSetOutroStart?.call();
    } else if (action == 'clear') {
      widget.onClearSkipPoints?.call();
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }
}

// 倍速菜单项组件
class _SpeedMenuItem extends StatefulWidget {
  final double speed;
  final bool isSelected;
  final bool isFullscreen;
  final VoidCallback onTap;
  final String? label;

  const _SpeedMenuItem({
    required this.speed,
    required this.isSelected,
    required this.isFullscreen,
    required this.onTap,
    this.label,
  });

  @override
  State<_SpeedMenuItem> createState() => _SpeedMenuItemState();
}

class _SpeedMenuItemState extends State<_SpeedMenuItem> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: widget.isFullscreen ? 48.0 : 36.0,
          color: _isHovering
              ? Colors.white.withValues(alpha: 0.1)
              : Colors.transparent,
          alignment: Alignment.center,
          child: Text(
            widget.label ?? '${widget.speed}x',
            style: TextStyle(
              color: widget.isSelected ? NexusTheme.accent : Colors.white,
              fontSize: widget.isFullscreen ? 14 : 12,
              fontWeight:
                  widget.isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

class CustomVideoProgressBar extends StatefulWidget {
  final Player player;
  final VoidCallback? onDragStart;
  final VoidCallback? onDragEnd;
  final VoidCallback? onDragUpdate;
  final Function(Duration)? onPositionUpdate;
  final void Function(Duration position)? onUserSeek;
  final Duration? dragPosition;
  final bool isSeekingViaSwipe;
  final bool live;

  const CustomVideoProgressBar({
    super.key,
    required this.player,
    this.onDragStart,
    this.onDragEnd,
    this.onDragUpdate,
    this.onPositionUpdate,
    this.onUserSeek,
    this.dragPosition,
    this.isSeekingViaSwipe = false,
    this.live = false,
  });

  @override
  State<CustomVideoProgressBar> createState() => _CustomVideoProgressBarState();
}

class _CustomVideoProgressBarState extends State<CustomVideoProgressBar> {
  bool _isDragging = false;
  double _dragValue = 0.0;
  bool _isHoveringThumb = false;
  bool _isSeeking = false; // 新增：标记是否正在 seek
  StreamSubscription? _positionSubscription;

  @override
  void initState() {
    super.initState();
    _positionSubscription = widget.player.stream.position.listen((_) {
      if (mounted && !_isDragging && !_isSeeking) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.player.state.duration;
    final position = widget.dragPosition ?? widget.player.state.position;

    double value = 0.0;
    if (duration.inMilliseconds > 0) {
      // live 模式下进度固定在最后
      if (widget.live) {
        value = 1.0;
      } else {
        value = position.inMilliseconds / duration.inMilliseconds;
      }
    }

    if (_isDragging && !widget.live) {
      value = _dragValue;
    }

    return MouseRegion(
      cursor: widget.live ? MouseCursor.defer : SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: widget.live ? null : (details) {
          _isDragging = true;
          widget.onDragStart?.call();
          _updateDragPosition(details.localPosition.dx, context);
        },
        onHorizontalDragUpdate: widget.live ? null : (details) {
          if (_isDragging) {
            widget.onDragUpdate?.call();
            _updateDragPosition(details.localPosition.dx, context);
          }
        },
        onHorizontalDragEnd: widget.live ? null : (details) async {
          if (_isDragging) {
            final seekPosition = Duration(
                milliseconds: (_dragValue * duration.inMilliseconds).round());
            
            setState(() {
              _isDragging = false;
              _isSeeking = true; // 标记开始 seek
            });
            
            widget.onUserSeek?.call(seekPosition);
            
            await widget.player.seek(seekPosition);
            // seek 完成后，延迟一小段时间再允许位置更新，确保播放器状态已同步
            await Future.delayed(const Duration(milliseconds: 100));

            if (!mounted) return;
            setState(() {
              _isSeeking = false; // 标记 seek 完成
            });
            
            widget.onDragEnd?.call();
          }
        },
        onTapDown: widget.live ? null : (details) async {
          widget.onDragStart?.call();
          _updateDragPosition(details.localPosition.dx, context);
          final seekPosition = Duration(
              milliseconds: (_dragValue * duration.inMilliseconds).round());
          
          setState(() {
            _isSeeking = true; // 标记开始 seek
          });
          
          widget.onUserSeek?.call(seekPosition);
          
          await widget.player.seek(seekPosition);
          // seek 完成后，延迟一小段时间再允许位置更新，确保播放器状态已同步
          await Future.delayed(const Duration(milliseconds: 100));

          if (!mounted) return;
          setState(() {
            _isSeeking = false; // 标记 seek 完成
          });
          
          widget.onDragEnd?.call();
        },
        child: Container(
          height: 24,
          color: Colors.transparent,
          child: Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final progressWidth = constraints.maxWidth;
                final progressValue = value.clamp(0.0, 1.0);
                final thumbPosition = (progressValue * progressWidth)
                    .clamp(8.0, progressWidth - 8.0);

                final trackHeight =
                    (_isHoveringThumb || _isDragging) ? 7.0 : 5.0;
                final trackTop = (24 - trackHeight) / 2;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 进度条背景轨道
                    AnimatedPositioned(
                      left: 0,
                      right: 0,
                      top: trackTop,
                      duration: const Duration(milliseconds: 150),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: trackHeight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(trackHeight / 2),
                          color: NexusTheme.playerTrack,
                        ),
                      ),
                    ),
                    // 已播放进度（品牌渐变）
                    AnimatedPositioned(
                      left: 0,
                      top: trackTop,
                      duration: const Duration(milliseconds: 150),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: progressValue * progressWidth,
                        height: trackHeight,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(trackHeight / 2),
                          gradient: NexusTheme.brandGradient,
                          boxShadow: [
                            BoxShadow(
                              color: NexusTheme.primary.withValues(alpha: 0.5),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // 可拖拽的圆形把手
                    Positioned(
                      left: thumbPosition - 8,
                      top: 4,
                      child: MouseRegion(
                        onEnter: (_) => setState(() => _isHoveringThumb = true),
                        onExit: (_) => setState(() => _isHoveringThumb = false),
                        child: AnimatedScale(
                          scale: (_isHoveringThumb ||
                                  _isDragging ||
                                  widget.isSeekingViaSwipe)
                              ? 1.35
                              : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: NexusTheme.primary,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: NexusTheme.primary.withValues(alpha: 0.6),
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _updateDragPosition(double dx, BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;

    final width = box.size.width;
    final value = (dx / width).clamp(0.0, 1.0);

    setState(() {
      _dragValue = value;
    });

    final duration = widget.player.state.duration;
    final position =
        Duration(milliseconds: (value * duration.inMilliseconds).round());

    widget.onPositionUpdate?.call(position);
  }
}

// 中央播放/暂停按钮组件 - 支持 hover 效果
class _CenterPlayButton extends StatefulWidget {
  final bool isPlaying;
  final bool isFullscreen;
  final VoidCallback onTap;

  const _CenterPlayButton({
    required this.isPlaying,
    required this.isFullscreen,
    required this.onTap,
  });

  @override
  State<_CenterPlayButton> createState() => _CenterPlayButtonState();
}

class _CenterPlayButtonState extends State<_CenterPlayButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    // 暂停时始终显示背景，播放时仅 hover 时显示背景
    final showBackground = !widget.isPlaying || _isHovering;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 背景圆形 - 使用 AnimatedOpacity 实现淡入淡出
            AnimatedOpacity(
              opacity: showBackground ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x99000000),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: NexusTheme.primary.withValues(alpha: 0.35),
                      blurRadius: 26,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: SizedBox(
                  width: widget.isFullscreen ? 64 : 48,
                  height: widget.isFullscreen ? 64 : 48,
                ),
              ),
            ),
            // 图标
            Padding(
              padding: const EdgeInsets.all(16),
              child: _SvgIcon(
                svgString: _PlayerIcon.pause(widget.isPlaying),
                size: widget.isFullscreen ? 64 : 48,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
