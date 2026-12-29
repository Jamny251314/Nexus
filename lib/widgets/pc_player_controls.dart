import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'nexus_loading_view.dart';
import '../theme/nexus_theme.dart';
import '../services/desktop_window_service.dart';

/// 播放器图标：采用 Flutter 内置 Material Icons（主流视频 App 同款矢量图标）
/// 系统字体图标在任意尺寸下均清晰，彻底避免自定义 SVG 变形/乱码问题。
class _PlayerIcons {
  static const IconData back = Icons.arrow_back_rounded;
  static const IconData play = Icons.play_arrow_rounded;
  static const IconData pause = Icons.pause_rounded;
  static const IconData prev = Icons.skip_previous_rounded;
  static const IconData next = Icons.skip_next_rounded;
  static const IconData favorite = Icons.favorite_border_rounded;
  static const IconData lock = Icons.lock_rounded;
  static const IconData lockOpen = Icons.lock_open_rounded;
  static const IconData fullscreen = Icons.fullscreen_rounded;
  static const IconData fullscreenExit = Icons.fullscreen_exit_rounded;
  static const IconData webFullscreen = Icons.crop_free_rounded;
  static const IconData volumeOff = Icons.volume_off_rounded;
  static const IconData volumeDown = Icons.volume_down_rounded;
  static const IconData volumeUp = Icons.volume_up_rounded;
  static const IconData brightness = Icons.brightness_6_rounded;
  static const IconData more = Icons.more_horiz_rounded;
  static const IconData pip = Icons.picture_in_picture_alt_rounded;
  static const IconData skipEnd = Icons.fast_forward_rounded;
  static const IconData skipStart = Icons.fast_rewind_rounded;
  static const IconData clear = Icons.delete_outline_rounded;
}

/// 通用图标组件：统一尺寸与着色，内部使用 Material Icons 字体图标
class _NexusIcon extends StatelessWidget {
  final IconData iconData;
  final double size;
  final Color color;

  const _NexusIcon({
    required this.iconData,
    this.size = 18,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Icon(iconData, size: size, color: color);
  }
}

/// 动态图标：根据状态返回 Material Icons 图标数据
class _PlayerIcon {
  static IconData volume(double level) {
    if (level == 0) return _PlayerIcons.volumeOff;
    if (level < 50) return _PlayerIcons.volumeDown;
    return _PlayerIcons.volumeUp;
  }

  static IconData fullscreen(bool isFs) =>
      isFs ? _PlayerIcons.fullscreenExit : _PlayerIcons.fullscreen;

  static IconData lock(bool isLocked) =>
      isLocked ? _PlayerIcons.lock : _PlayerIcons.lockOpen;

  static IconData pause(bool isPlaying) =>
      isPlaying ? _PlayerIcons.pause : _PlayerIcons.play;

  static IconData speedIcon() => _PlayerIcons.more;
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
    this.padding = const EdgeInsets.all(7),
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
          // 参照手机端：默认完全透明，仅在鼠标悬停时淡显轻微圆形高亮
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _isHovering
                ? Colors.white.withValues(alpha: 0.16)
                : Colors.transparent,
          ),
          child: AnimatedScale(
            scale: _isHovering ? 1.06 : 1.0,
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
  final VoidCallback? onPrevEpisode;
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
  final String? videoTitle;
  final int? currentEpisodeIndex;
  final int? totalEpisodes;
  final String? sourceName;

  /// 宽屏模式切换（B 站式：隐藏下方信息区）
  final ValueChanged<bool>? onWideScreenChanged;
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
    this.onPrevEpisode,
    this.onPause,
    this.onUserSeek,
    this.onSetIntroEnd,
    this.onSetOutroStart,
    this.onClearSkipPoints,
    required this.videoUrl,
    this.isLastEpisode = false,
    this.isLoadingVideo = false,
    this.videoTitle,
    this.currentEpisodeIndex,
    this.totalEpisodes,
    this.sourceName,
    this.onWideScreenChanged,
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

  /// 锁屏状态：锁定后隐藏所有控件并屏蔽手势，仅保留右侧居中的解锁图标
  bool _isLocked = false;

  /// 手机端同款「更多」设置面板（倍速 / 音量增强 / 折叠的桌面功能）
  bool _showMoreMenu = false;

  /// 「更多」蓝点仅在设置刚变更时短暂提示，不常驻
  bool _showMoreBadge = false;
  Timer? _moreBadgeTimer;

  /// 键盘/滚轮调节音量时的临时 HUD
  bool _showVolumeHud = false;
  Timer? _volumeHudTimer;

  /// 锁屏提示条（短暂显示）
  String? _statusHint;
  Timer? _statusHintTimer;

  /// 独立音量按钮的悬停竖向滑块
  bool _showVolumeMenu = false;
  final GlobalKey _volumeButtonKey = GlobalKey();
  bool _isHoveringVolumeButton = false;
  bool _isHoveringVolumeMenu = false;
  Timer? _volumeMenuHideTimer;
  double _volumeBeforeMute = 100.0;
  final FocusNode _focusNode = FocusNode();
  bool _alwaysOnTop = false;
  bool _isWide = false;

  // 全局快捷键：焦点被画面或按钮抢走时，空格键仍然可以控制播放/暂停
  late final bool Function(KeyEvent event) _globalKeyHandler = _handleGlobalKey;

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
    _volumeHudTimer?.cancel();
    _moreBadgeTimer?.cancel();
    _statusHintTimer?.cancel();
    _volumeMenuHideTimer?.cancel();
    _playingSubscription?.cancel();
    _positionSubscription?.cancel();
    HardwareKeyboard.instance.removeHandler(_globalKeyHandler);
    _focusNode.dispose();
    super.dispose();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    // 「更多」面板、音量滑块悬停或锁屏时，不自动隐藏控件
    if (_showMoreMenu ||
        _isLocked ||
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

  /// 「更多」蓝点短暂提示后自动消失
  void _showMoreBadgeTemporarily() {
    _moreBadgeTimer?.cancel();
    setState(() => _showMoreBadge = true);
    _moreBadgeTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _showMoreBadge = false);
    });
  }

  void _showStatusHint(String message) {
    _statusHintTimer?.cancel();
    setState(() => _statusHint = message);
    _statusHintTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _statusHint = null);
    });
  }

  /// 锁定/解锁画面：锁定后立即隐藏控件，仅保留右侧居中的无背景锁图标
  void _toggleLock() {
    setState(() {
      _isLocked = !_isLocked;
      _controlsVisible = !_isLocked;
      if (_isLocked) _showMoreMenu = false;
    });
    if (_isLocked) {
      _hideTimer?.cancel();
    } else {
      _startHideTimer();
    }
    _showStatusHint(_isLocked ? '已锁定屏幕' : '已解锁屏幕');
  }

  /// 鼠标滚轮调节音量（上滚增大、下滚减小）
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || _isLocked) return;
    final delta = event.scrollDelta.dy;
    if (delta == 0) return;
    final step = delta < 0 ? 5.0 : -5.0;
    final next = (widget.baseVolume + step).clamp(0.0, 100.0);
    widget.onSetBaseVolume(next);
    setState(() {});
    _showVolumeHudTemporarily();
    _onUserInteraction();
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

  void _showVolumeHudTemporarily() {
    _volumeHudTimer?.cancel();
    setState(() => _showVolumeHud = true);
    _volumeHudTimer = Timer(const Duration(seconds: 1), () {
      if (mounted) setState(() => _showVolumeHud = false);
    });
  }

  void _onBlankAreaTap() {
    if (_isLocked || widget.live) return;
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
    if (_isLocked) return;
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
    if (!mounted || _isLocked || widget.live) return;

    setState(() {
      _isSeekingViaSwipe = true;
      _swipeStartX = details.globalPosition.dx;
      _swipeStartPosition = widget.player.state.position;
      _controlsVisible = true;
    });

    _hideTimer?.cancel();
  }

  void _onSwipeUpdate(DragUpdateDetails details) {
    if (!mounted ||
        _isLocked ||
        !_isSeekingViaSwipe ||
        _screenSize == null ||
        widget.live) {
      return;
    }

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
    if (!mounted || _isLocked || !_isSeekingViaSwipe || widget.live) return;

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

  // 处理键盘事件
  /// 全局空格键处理：播放器 Focus 失焦时仍能播放/暂停
  bool _handleGlobalKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey != LogicalKeyboardKey.space) return false;
    // 空格键由全局监听器统一处理，不依赖播放器是否持有焦点
    // 菜单弹出时不响应空格键
    if (_isLocked || _showMoreMenu) return false;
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
      // 锁屏时 ESC 可解锁，其余快捷键屏蔽以避免误操作
      if (_isLocked) {
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          _toggleLock();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }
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
        _showVolumeHudTemporarily();
        return KeyEventResult.handled;
      }
      // 下方向键减少音量 10%
      else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        final newVolume = (widget.baseVolume - 10).clamp(0.0, 100.0);
        widget.onSetBaseVolume(newVolume);
        // 显示控制栏和音量条
        _onUserInteraction();
        _showVolumeHudTemporarily();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    // 如果正在加载视频，只显示加载界面
    if (widget.isLoadingVideo) {
      return const _NexusLoadingView();
    }

    // 使用网页全屏或真全屏的样式
    final effectiveFullscreen = _isWebFullscreen || _isFullscreen;

    return Listener(
      onPointerSignal: _onPointerSignal,
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyEvent,
        child: MouseRegion(
          cursor: (effectiveFullscreen && !_controlsVisible)
              ? SystemMouseCursors.none
              : SystemMouseCursors.basic,
          onEnter: (_) {
            // 锁屏时不响应鼠标显隐；否则显示控制栏并启动隐藏定时器
            if (_isLocked) return;
            if (!_controlsVisible) {
              setState(() {
                _controlsVisible = true;
              });
            }
            _startHideTimer();
          },
          onHover: (_) {
            if (_isLocked) return;
            if (!_controlsVisible) {
              setState(() {
                _controlsVisible = true;
              });
            }
            _startHideTimer();
          },
          onExit: (_) {
            // 鼠标移出时立即隐藏控制栏；「更多」面板打开或锁屏时保持状态
            _hideTimer?.cancel();
            if (_controlsVisible && !_showMoreMenu && !_isLocked) {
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
                  opacity: (_controlsVisible && !_isLocked) ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    child: Container(
                      height: effectiveFullscreen ? 120 : 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            NexusTheme.playerScrimTop,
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
                  opacity: (_controlsVisible && !_isLocked) ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    child: Container(
                      height: effectiveFullscreen ? 140 : 100,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            NexusTheme.playerScrimBottom,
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
                  opacity: (_controlsVisible && !_isLocked) ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: !_controlsVisible || _isLocked,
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
                      child: _NexusIcon(
                        iconData: _PlayerIcons.back,
                        color: Colors.white,
                        size: effectiveFullscreen ? 24 : 20,
                      ),
                    ),
                  ),
                ),
              ),
              // 锁屏控件：画面右侧垂直居中、无背景填充，锁定时常显以便解锁
              Positioned(
                right: effectiveFullscreen ? 16.0 : 12.0,
                top: 0,
                bottom: 0,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: (_isLocked || _controlsVisible) ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: IgnorePointer(
                      ignoring: !_isLocked && !_controlsVisible,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: GestureDetector(
                          onTap: _toggleLock,
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Tooltip(
                              message: _isLocked ? '解锁屏幕' : '锁定屏幕',
                              child: _NexusIcon(
                                iconData: _isLocked
                                    ? _PlayerIcons.lock
                                    : _PlayerIcons.lockOpen,
                                color: Colors.white,
                                size: effectiveFullscreen ? 24 : 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // 全屏时顶部显示视频标题（B 站式）
              if (effectiveFullscreen)
                Positioned(
                  top: effectiveFullscreen ? 14 : 8,
                  left: 60,
                  child: AnimatedOpacity(
                    opacity: (_controlsVisible && !_isLocked) ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: IgnorePointer(
                      child: Text(
                        widget.videoTitle ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              // 中央播放按钮：仅在暂停/开始播放时显示手机端同款圆形磨砂按钮，
              // 播放中完全隐藏，避免裸白图标压住字幕与画面。
              if (!_isLocked && !widget.player.state.playing)
                Positioned.fill(
                  child: Center(
                    child: AnimatedOpacity(
                      opacity: 1.0,
                      duration: const Duration(milliseconds: 200),
                      child: _CenterPlayButton(
                        isFullscreen: effectiveFullscreen,
                        onTap: () {
                          _onUserInteraction();
                          widget.player.play();
                        },
                      ),
                    ),
                  ),
                ),
              // 进度条
              Positioned(
                bottom: effectiveFullscreen ? 58.0 : 52.0,
                left: 0,
                right: 0,
                child: AnimatedOpacity(
                  opacity: (_controlsVisible && !_isLocked) ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: !_controlsVisible || _isLocked,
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
              // 底部控制栏：参照手机端单行紧凑布局，窄窗口自动折叠次要入口到「更多」
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: AnimatedOpacity(
                  opacity: (_controlsVisible && !_isLocked) ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: !_controlsVisible || _isLocked,
                    child: GestureDetector(
                      onTap: () {},
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: effectiveFullscreen ? 16.0 : 10.0,
                          right: effectiveFullscreen ? 16.0 : 10.0,
                          bottom: effectiveFullscreen ? 10.0 : 8.0,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final width = constraints.maxWidth;
                            // 窄窗口自动折叠桌面专属快捷入口，保证任何宽度都不裁切
                            final compact = width < 720;
                            final narrow = width < 420;
                            final iconSize = effectiveFullscreen ? 24.0 : 22.0;
                            final position =
                                _dragPosition ?? widget.player.state.position;
                            final duration = widget.player.state.duration;

                            Widget controlIcon(
                              IconData icon,
                              VoidCallback onTap, {
                              String? tooltip,
                              Color? color,
                              double size = 22,
                            }) {
                              return HoverButton(
                                onTap: onTap,
                                child: tooltip == null
                                    ? _NexusIcon(
                                        iconData: icon,
                                        color: color ?? Colors.white,
                                        size: size,
                                      )
                                    : Tooltip(
                                        message: tooltip,
                                        child: _NexusIcon(
                                          iconData: icon,
                                          color: color ?? Colors.white,
                                          size: size,
                                        ),
                                      ),
                              );
                            }

                            return Row(
                              children: [
                                // 左组：与手机端一致（上一集 / 播放暂停 / 下一集 / 时间）
                                if (!widget.live)
                                  controlIcon(
                                    _PlayerIcons.prev,
                                    () {
                                      _onUserInteraction();
                                      widget.onPrevEpisode?.call();
                                    },
                                    tooltip: '上一集',
                                    size: narrow ? 20 : iconSize,
                                  ),
                                controlIcon(
                                  _PlayerIcon.pause(
                                      widget.player.state.playing),
                                  _togglePlayPause,
                                  tooltip:
                                      widget.player.state.playing ? '暂停' : '播放',
                                  size: narrow
                                      ? 23
                                      : (effectiveFullscreen ? 28 : 25),
                                ),
                                if (!widget.isLastEpisode && !widget.live)
                                  controlIcon(
                                    _PlayerIcons.next,
                                    () {
                                      _onUserInteraction();
                                      widget.onNextEpisode?.call();
                                    },
                                    tooltip: '下一集',
                                    size: narrow ? 20 : iconSize,
                                  ),
                                // 时间用 Expanded 吸收剩余空间，窄屏只显示当前时间，绝不挤压右侧按钮
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: widget.live
                                        ? Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: const BoxDecoration(
                                                  color: NexusTheme.accent,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              const Text(
                                                '直播',
                                                style: TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          )
                                        : Text(
                                            narrow
                                                ? _formatDuration(position)
                                                : '${_formatDuration(position)} / ${_formatDuration(duration)}',
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: narrow ? 11 : 12,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                  ),
                                ),
                                // 独立音量入口：悬停即显竖向滑块，点击静音/恢复，滚轮也可调节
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
                                    setState(
                                        () => _isHoveringVolumeButton = false);
                                    Future.delayed(
                                        const Duration(milliseconds: 120), () {
                                      if (mounted &&
                                          !_isHoveringVolumeButton &&
                                          !_isHoveringVolumeMenu) {
                                        setState(() => _showVolumeMenu = false);
                                        _startHideTimer();
                                      }
                                    });
                                  },
                                  child: GestureDetector(
                                    onTap: () {
                                      _onUserInteraction();
                                      if (widget.baseVolume > 0) {
                                        _volumeBeforeMute = widget.baseVolume;
                                        widget.onSetBaseVolume(0);
                                      } else {
                                        widget
                                            .onSetBaseVolume(_volumeBeforeMute);
                                      }
                                      setState(() {});
                                    },
                                    child: Container(
                                      padding: EdgeInsets.all(narrow ? 6 : 7),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _isHoveringVolumeButton
                                            ? Colors.white
                                                .withValues(alpha: 0.16)
                                            : Colors.transparent,
                                      ),
                                      child: Tooltip(
                                        message: '音量（支持鼠标滚轮）',
                                        child: _NexusIcon(
                                          iconData: _PlayerIcon.volume(
                                              widget.baseVolume),
                                          color: Colors.white,
                                          size: narrow ? 20 : iconSize,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // 右组：宽窗口显示桌面专属快捷入口，窄窗口自动收进「更多」
                                if (!compact) ...[
                                  controlIcon(
                                    Icons.aspect_ratio_rounded,
                                    () {
                                      _onUserInteraction();
                                      setState(() => _isWide = !_isWide);
                                      widget.onWideScreenChanged?.call(_isWide);
                                    },
                                    tooltip: _isWide ? '退出宽屏' : '宽屏',
                                    color: _isWide
                                        ? NexusTheme.accent
                                        : Colors.white,
                                    size: iconSize,
                                  ),
                                  if (!_isFullscreen)
                                    controlIcon(
                                      _PlayerIcons.webFullscreen,
                                      () {
                                        _onUserInteraction();
                                        _toggleWebFullscreen();
                                      },
                                      tooltip:
                                          _isWebFullscreen ? '退出网页全屏' : '网页全屏',
                                      color: _isWebFullscreen
                                          ? NexusTheme.accent
                                          : Colors.white,
                                      size: iconSize,
                                    ),
                                ],
                                if (!widget.live)
                                  controlIcon(
                                    _PlayerIcons.skipEnd,
                                    () {
                                      _onUserInteraction();
                                      _showSkipPointsMenu();
                                    },
                                    tooltip: '片头/片尾设置（对本剧所有集生效）',
                                    size: narrow ? 19 : iconSize,
                                  ),
                                // 更多：倍速 / 音量增强 / 折叠的桌面功能
                                HoverButton(
                                  onTap: () {
                                    _onUserInteraction();
                                    setState(
                                        () => _showMoreMenu = !_showMoreMenu);
                                  },
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Tooltip(
                                        message: '更多设置',
                                        child: _NexusIcon(
                                          iconData: _PlayerIcons.more,
                                          color: _showMoreMenu
                                              ? NexusTheme.accent
                                              : Colors.white,
                                          size: narrow ? 20 : iconSize,
                                        ),
                                      ),
                                      if (_showMoreBadge)
                                        Positioned(
                                          right: 1,
                                          top: 1,
                                          child: Container(
                                            width: 5,
                                            height: 5,
                                            decoration: const BoxDecoration(
                                              color: NexusTheme.accent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                controlIcon(
                                  _isFullscreen
                                      ? _PlayerIcons.fullscreenExit
                                      : _PlayerIcons.fullscreen,
                                  () {
                                    _onUserInteraction();
                                    _toggleFullscreen();
                                  },
                                  tooltip: _isFullscreen ? '退出全屏' : '全屏',
                                  size: narrow
                                      ? 22
                                      : (effectiveFullscreen ? 27 : 24),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // 点击面板外关闭「更多」
              if (_showMoreMenu)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => setState(() => _showMoreMenu = false),
                    behavior: HitTestBehavior.translucent,
                    child: const SizedBox.expand(),
                  ),
                ),
              if (_showMoreMenu) _buildMoreMenu(effectiveFullscreen),
              if (_showVolumeMenu) _buildVolumeMenu(),
              if (_showVolumeHud) _buildVolumeHud(),
              if (_statusHint != null) _buildStatusHint(_statusHint!),
            ],
          ),
        ),
      ),
    );
  }

  /// 手机端同款「更多」设置面板：倍速、音量、音量增强，以及窄窗口折叠的桌面功能
  Widget _buildMoreMenu(bool effectiveFullscreen) {
    // 以播放器自身宽度判断折叠状态，避免大屏上的小窗口错误显示完整按钮
    final playerWidth =
        context.size?.width ?? MediaQuery.of(context).size.width;
    final maxPanelWidth = (playerWidth - 24).clamp(200.0, 360.0);
    final panelWidth =
        (effectiveFullscreen ? 320.0 : 288.0).clamp(200.0, maxPanelWidth);
    final compact = playerWidth < 720;
    final speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
    final boosts = [1.0, 1.5, 2.0, 3.0];
    final currentSpeed = widget.player.state.rate;

    Widget chip(String label, bool selected, VoidCallback onTap) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: selected
                  ? NexusTheme.accent.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected ? NexusTheme.accent : Colors.transparent,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected
                    ? NexusTheme.accent
                    : Colors.white.withValues(alpha: 0.88),
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ),
      );
    }

    Widget optionRow(
      IconData icon,
      String title,
      String trailing,
      bool active,
      VoidCallback onTap,
    ) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: Colors.white70),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
              Text(
                trailing,
                style: TextStyle(
                  color: active
                      ? NexusTheme.accent
                      : Colors.white.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Positioned(
      right: effectiveFullscreen ? 16 : 10,
      bottom: effectiveFullscreen ? 52 : 48,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: panelWidth,
          padding: const EdgeInsets.all(14),
          constraints: BoxConstraints(
            maxHeight: (context.size?.height ?? 400) - 64,
          ),
          decoration: BoxDecoration(
            color: const Color(0xF01C1C1E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 20,
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.live) ...[
                  const Text(
                    '播放速度',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: speeds
                        .map(
                          (speed) => chip(
                            '${speed}x',
                            (speed - currentSpeed).abs() < 0.01,
                            () {
                              widget.onSetSpeed(speed);
                              _showMoreBadgeTemporarily();
                              setState(() {});
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                ],
                const Text(
                  '音量增强',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: boosts
                      .map(
                        (boost) => chip(
                          boost == 1.0 ? '原始' : '${boost.toStringAsFixed(1)}x',
                          (boost - widget.volumeBoost).abs() < 0.01,
                          () {
                            widget.onSetVolumeBoost(boost);
                            _showMoreBadgeTemporarily();
                            setState(() {});
                          },
                        ),
                      )
                      .toList(),
                ),
                const Divider(height: 1, color: Colors.white12),
                const SizedBox(height: 2),
                if (compact && !_isFullscreen)
                  optionRow(
                    Icons.aspect_ratio_rounded,
                    '宽屏',
                    _isWide ? '已开启' : '关闭',
                    _isWide,
                    () {
                      _onUserInteraction();
                      setState(() => _isWide = !_isWide);
                      widget.onWideScreenChanged?.call(_isWide);
                    },
                  ),
                if (compact && !_isFullscreen)
                  optionRow(
                    _PlayerIcons.webFullscreen,
                    '网页全屏',
                    _isWebFullscreen ? '已开启' : '关闭',
                    _isWebFullscreen,
                    () {
                      setState(() => _showMoreMenu = false);
                      _toggleWebFullscreen();
                    },
                  ),
                if (DesktopWindowService.isSupported)
                  optionRow(
                    _alwaysOnTop ? _PlayerIcons.lock : _PlayerIcons.lockOpen,
                    '窗口置顶',
                    _alwaysOnTop ? '已开启' : '关闭',
                    _alwaysOnTop,
                    _toggleAlwaysOnTop,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 键盘上下键调节音量时的轻量提示条
  Widget _buildVolumeHud() {
    return Positioned(
      right: 16,
      bottom: 96,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xE6222222),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_PlayerIcon.volume(widget.baseVolume),
                size: 16, color: Colors.white),
            const SizedBox(width: 8),
            SizedBox(
              width: 90,
              child: LinearProgressIndicator(
                value: (widget.baseVolume / 100).clamp(0.0, 1.0),
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                valueColor: AlwaysStoppedAnimation<Color>(NexusTheme.accent),
                minHeight: 3,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${widget.baseVolume.round()}%',
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  /// 独立音量按钮悬停弹出的竖向音量滑块
  Widget _buildVolumeMenu() {
    final renderBox =
        _volumeButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return const SizedBox.shrink();

    final buttonPosition = renderBox.localToGlobal(Offset.zero);
    final buttonSize = renderBox.size;
    const menuWidth = 40.0;
    const menuHeight = 160.0;
    final currentVolume = widget.baseVolume;
    final effectiveFullscreen = _isWebFullscreen || _isFullscreen;

    return Positioned(
      left: buttonPosition.dx + buttonSize.width / 2 - menuWidth / 2,
      top: buttonPosition.dy - menuHeight - (effectiveFullscreen ? 6 : 10),
      child: MouseRegion(
        onEnter: (_) {
          setState(() => _isHoveringVolumeMenu = true);
          _hideTimer?.cancel();
        },
        onExit: (_) {
          setState(() => _isHoveringVolumeMenu = false);
          Future.delayed(const Duration(milliseconds: 120), () {
            if (mounted && !_isHoveringVolumeButton && !_isHoveringVolumeMenu) {
              setState(() => _showVolumeMenu = false);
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
              color: const Color(0xF01C1C1E),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    '${currentVolume.round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onVerticalDragStart: (details) =>
                              _updateVerticalVolume(details.localPosition.dy,
                                  constraints.maxHeight),
                          onVerticalDragUpdate: (details) =>
                              _updateVerticalVolume(details.localPosition.dy,
                                  constraints.maxHeight),
                          onTapDown: (details) => _updateVerticalVolume(
                              details.localPosition.dy, constraints.maxHeight),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 4,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  color: Colors.white.withValues(alpha: 0.3),
                                ),
                              ),
                              Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor:
                                      (currentVolume / 100).clamp(0.0, 1.0),
                                  child: Container(
                                    width: 4,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(2),
                                      color: NexusTheme.accent,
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
    );
  }

  void _updateVerticalVolume(double localY, double height) {
    if (height <= 0) return;
    final volume = ((1 - localY / height) * 100).clamp(0.0, 100.0);
    widget.onSetBaseVolume(volume);
    setState(() {});
  }

  /// 锁屏/解锁等操作的短暂提示
  Widget _buildStatusHint(String message) {
    return Positioned(
      bottom: 100,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xD91C1C1E),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 12),
          ),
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
            Text('设置按「本剧」保存，对本剧所有分集生效并自动跳过',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
            SizedBox(height: 6),
            Text('播放到片头结束时点「片头」，下次自动跳到正片',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
            SizedBox(height: 6),
            Text('播放到片尾开始时点「片尾」，之后自动跳下一集',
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
        onHorizontalDragStart: widget.live
            ? null
            : (details) {
                _isDragging = true;
                widget.onDragStart?.call();
                _updateDragPosition(details.localPosition.dx, context);
              },
        onHorizontalDragUpdate: widget.live
            ? null
            : (details) {
                if (_isDragging) {
                  widget.onDragUpdate?.call();
                  _updateDragPosition(details.localPosition.dx, context);
                }
              },
        onHorizontalDragEnd: widget.live
            ? null
            : (details) async {
                if (_isDragging) {
                  final seekPosition = Duration(
                      milliseconds:
                          (_dragValue * duration.inMilliseconds).round());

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
        onTapDown: widget.live
            ? null
            : (details) async {
                widget.onDragStart?.call();
                _updateDragPosition(details.localPosition.dx, context);
                final seekPosition = Duration(
                    milliseconds:
                        (_dragValue * duration.inMilliseconds).round());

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
                    .clamp(6.0, progressWidth - 6.0);

                final trackHeight =
                    (_isHoveringThumb || _isDragging) ? 5.0 : 3.0;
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
                        ),
                      ),
                    ),
                    // 可拖拽的圆形把手（仅在悬停/拖拽时放大，平时轻量不抢眼）
                    Positioned(
                      left: thumbPosition - 6,
                      top: 6,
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
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: NexusTheme.accent,
                                width: 2,
                              ),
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

// 中央播放按钮：与手机端一致的半透明圆形磨砂样式，仅在暂停时显示
class _CenterPlayButton extends StatefulWidget {
  final bool isFullscreen;
  final VoidCallback onTap;

  const _CenterPlayButton({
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
    final iconSize = widget.isFullscreen ? 64.0 : 48.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isHovering ? 1.06 : 1.0,
          duration: const Duration(milliseconds: 150),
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
            child: _NexusIcon(
              iconData: _PlayerIcons.play,
              size: iconSize,
            ),
          ),
        ),
      ),
    );
  }
}

/// Nexus 品牌加载动画：旋转渐变环 + 呼吸徽标 + 品牌文字
/// 播放器内视频加载态：复用三端统一的 Nexus 品牌加载动画。
class _NexusLoadingView extends StatelessWidget {
  const _NexusLoadingView();

  @override
  Widget build(BuildContext context) {
    return const NexusLoadingView(
      message: '正在加载...',
      backgroundColor: Color(0xB3000000),
      scale: 1.0,
    );
  }
}
