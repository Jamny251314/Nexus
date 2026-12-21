import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:pip/pip.dart';
import '../services/user_data_service.dart';
import 'mobile_player_controls.dart';
import 'pc_player_controls.dart';
import 'video_player_surface.dart';

class VideoPlayerWidget extends StatefulWidget {
  final VideoPlayerSurface surface;
  final String? url;
  final Map<String, String>? headers;
  final VoidCallback? onBackPressed;
  final Function(VideoPlayerWidgetController)? onControllerCreated;
  final VoidCallback? onReady;
  final VoidCallback? onNextEpisode;
  final VoidCallback? onPrevEpisode;
  final VoidCallback? onVideoCompleted;
  /// 片尾跳过时间点到达时触发（区别于自然播放完成）
  final VoidCallback? onOutroReached;
  /// 片头/片尾跳过设置入口（由两端控制条触发）
  final VoidCallback? onSetIntroEnd;
  final VoidCallback? onSetOutroStart;
  final VoidCallback? onClearSkipPoints;
  final VoidCallback? onPause;
  final bool isLastEpisode;
  final Function(dynamic)? onCastStarted;
  final String? videoTitle;
  final int? currentEpisodeIndex;
  final int? totalEpisodes;
  final String? sourceName;
  final Function(bool isWebFullscreen)? onWebFullscreenChanged;
  /// 宽屏模式切换（仅 PC 播放器控件使用）
  final ValueChanged<bool>? onWideScreenChanged;
  final VoidCallback? onExitFullScreen;
  final bool live;
  final Function(bool isPipMode)? onPipModeChanged;

  const VideoPlayerWidget({
    super.key,
    this.surface = VideoPlayerSurface.mobile,
    this.url,
    this.headers,
    this.onBackPressed,
    this.onControllerCreated,
    this.onReady,
    this.onNextEpisode,
    this.onPrevEpisode,
    this.onVideoCompleted,
    this.onOutroReached,
    this.onSetIntroEnd,
    this.onSetOutroStart,
    this.onClearSkipPoints,
    this.onPause,
    this.isLastEpisode = false,
    this.onCastStarted,
    this.videoTitle,
    this.currentEpisodeIndex,
    this.totalEpisodes,
    this.sourceName,
    this.onWebFullscreenChanged,
    this.onWideScreenChanged,
    this.onExitFullScreen,
    this.live = false,
    this.onPipModeChanged,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class VideoPlayerWidgetController {
  VideoPlayerWidgetController._(this._state);
  final _VideoPlayerWidgetState _state;

  Future<void> updateDataSource(
    String url, {
    Duration? startAt,
    Map<String, String>? headers,
  }) async {
    await _state._updateDataSource(
      url,
      startAt: startAt,
      headers: headers,
    );
  }

  Future<void> seekTo(Duration position) async {
    // 主动 seek 属于用户/程序预期行为，先登记目标位置，
    // 防止被广告回退检测误判为"异常回退"而重复 seek。
    _state._expectedSeekPosition = position;
    _state._lastTrackedPosition = position;
    await _state._player?.seek(position);
  }

  /// 开始切集/换源：告知播放器不要将接下来的位置回退视为广告插入
  void beginExternalSwitch() {
    _state._allowPositionRestore = false;
    _state._restoreAttempted = false;
    _state._lastTrackedPosition = Duration.zero;
    _state._expectedSeekPosition = null;
    _state._introSkipped = false;
    _state._outroTriggered = false;
  }

  /// 结束切集/换源，恢复广告回退检测
  void endExternalSwitch() {
    _state._allowPositionRestore = true;
  }

  /// 设置片头/片尾跳过时间点（移植自 OrionTV 的长处）
  void setSkipPoints({Duration? introEnd, Duration? outroStart}) {
    _state._introEndTime = introEnd;
    _state._outroStartTime = outroStart;
    _state._introSkipped = false;
    _state._outroTriggered = false;
  }

  Duration? get currentPosition => _state._player?.state.position;

  Duration? get duration => _state._player?.state.duration;

  bool get isPlaying => _state._player?.state.playing ?? false;

  Future<void> pause() async {
    await _state._player?.pause();
  }

  Future<void> play() async {
    await _state._player?.play();
  }

  void addProgressListener(VoidCallback listener) {
    _state._addProgressListener(listener);
  }

  void removeProgressListener(VoidCallback listener) {
    _state._removeProgressListener(listener);
  }

  Future<void> setSpeed(double speed) async {
    await _state._setPlaybackSpeed(speed);
  }

  double get playbackSpeed => _state._playbackSpeed.value;

  Future<void> setVolume(double volume) async {
    await _state._player?.setVolume(volume);
  }

  double? get volume => _state._player?.state.volume;

  /// 音量增强倍率（1.0=原始，最高 3.0）。设置后自动应用到当前播放器。
  Future<void> setVolumeBoost(double boost) async {
    await _state._setVolumeBoost(boost);
  }

  double get volumeBoost => _state._volumeBoost;

  /// 设置基础音量（0~100），实际音量 = 基础音量 × 增益倍率
  Future<void> setBaseVolume(double volume) async {
    await _state._setBaseVolume(volume);
  }

  double get baseVolume => _state._baseVolume;

  void exitWebFullscreen() {
    _state._exitWebFullscreen();
  }

  /// 是否处于真全屏（桌面端 media_kit 全屏）
  bool get isFullscreen => _state._videoState?.isFullscreen() ?? false;

  /// 主动退出真全屏（供页面级 ESC 兜底调用）
  void exitFullscreen() {
    final state = _state._videoState;
    if (state != null && state.isFullscreen()) {
      state.exitFullscreen();
    }
  }

  Future<void> dispose() async {
    await _state._externalDispose();
  }

  bool get isPipMode => _state._isPipMode;
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget>
    with WidgetsBindingObserver {
  Player? _player;
  VideoController? _videoController;
  VideoState? _videoState;
  bool _isInitialized = false;
  bool _hasCompleted = false;
  bool _isLoadingVideo = false;
  String? _currentUrl;
  Map<String, String>? _currentHeaders;
  final List<VoidCallback> _progressListeners = [];
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<bool>? _playingSubscription;
  StreamSubscription<bool>? _completedSubscription;
  StreamSubscription<Duration>? _durationSubscription;
  final ValueNotifier<double> _playbackSpeed = ValueNotifier<double>(1.0);
  bool _playerDisposed = false;
  VoidCallback? _exitWebFullscreenCallback;

  // ===== 广告插入防护（融合版新增）=====
  /// 上一次跟踪到的播放位置，用于识别广告导致的异常回退
  Duration _lastTrackedPosition = Duration.zero;
  /// 主动 seek / 切集时暂停回退恢复，避免把用户操作误判为广告
  bool _allowPositionRestore = true;
  /// 每个媒体段只尝试一次自动恢复，避免 seek 循环
  bool _restoreAttempted = false;
  /// 外部明确指定的目标位置（播放位置到达后清除）
  Duration? _expectedSeekPosition;
  /// 片头跳过：播放到达该位置后自动跳到正片
  Duration? _introEndTime;
  /// 片尾跳过：播放到达该位置后自动触发下一集
  Duration? _outroStartTime;
  /// 片头/片尾自动跳过的单次触发锁
  bool _introSkipped = false;
  bool _outroTriggered = false;
  final Pip _pip = Pip();
  bool _isPipMode = false;

  // ===== 音量增强（融合版新增）=====
  /// 音量增益倍率，1.0 表示原始音量，最高 3.0
  double _volumeBoost = 1.0;
  /// 用户设置的系统/播放器基础音量（0~100）
  double _baseVolume = 100.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentUrl = widget.url;
    _currentHeaders = widget.headers;
    _loadVolumeBoost();
    _initializePlayer();
    _setupPip();
    _registerPipObserver();
    widget.onControllerCreated?.call(VideoPlayerWidgetController._(this));
  }

  @override
  void didUpdateWidget(covariant VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.headers != oldWidget.headers && widget.headers != null) {
      _currentHeaders = widget.headers;
    }
    if (widget.url != oldWidget.url && widget.url != null) {
      unawaited(_updateDataSource(widget.url!));
    }
  }

  /// 从本地读取音量增益倍率（异步），读取后应用到播放器
  Future<void> _loadVolumeBoost() async {
    final boost = await UserDataService.getVolumeBoost();
    _volumeBoost = boost;
    await _applyVolumeBoost();
  }

  /// 应用音量增益：底层 mpv 的 volume 允许超过 100，
  /// 因此基础音量 × 倍率即可实现放大（如 100 × 2.0 = 200）。
  Future<void> _applyVolumeBoost() async {
    if (_playerDisposed || _player == null) return;
    final target = (_baseVolume * _volumeBoost).clamp(0.0, 300.0);
    try {
      await _player!.setVolume(target);
    } catch (e) {
      debugPrint('VideoPlayerWidget: 应用音量增强失败 $e');
    }
  }

  /// 设置音量增益倍率并持久化
  Future<void> _setVolumeBoost(double boost) async {
    _volumeBoost = boost.clamp(1.0, 3.0);
    await UserDataService.saveVolumeBoost(_volumeBoost);
    await _applyVolumeBoost();
    if (mounted) {
      setState(() {});
    }
  }

  /// 设置基础音量（0~100）并应用增益
  Future<void> _setBaseVolume(double volume) async {
    _baseVolume = volume.clamp(0.0, 100.0);
    await _applyVolumeBoost();
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initializePlayer() async {
    if (_playerDisposed) {
      return;
    }
    _player = Player();
    _videoController = VideoController(_player!);
    // 初始化播放器后立即应用已保存的音量增强
    await _applyVolumeBoost();
    _setupPlayerListeners();
    if (_currentUrl != null) {
      await _openCurrentMedia();
    }
    if (!mounted || _playerDisposed) return;
    setState(() {
      _isInitialized = true;
    });
  }

  Future<void> _openCurrentMedia({Duration? startAt}) async {
    if (_playerDisposed || _player == null || _currentUrl == null) {
      return;
    }
    setState(() {
      _isLoadingVideo = true;
    });
    try {
      // 记住上次播放状态：上次暂停则进入后保持暂停，否则自动续播
      final shouldPlay = await UserDataService.getWasPlaying();
      await _player!.open(
        Media(
          _currentUrl!,
          start: startAt,
          httpHeaders: _currentHeaders ?? const <String, String>{},
        ),
        play: shouldPlay,
      );
      if (!mounted || _playerDisposed || _player == null) return;
      await _player!.setRate(_playbackSpeed.value);
      // 换源/切集后重新应用音量增强，避免内核重置音量
      await _applyVolumeBoost();
      if (!mounted || _playerDisposed) return;
      setState(() {
        _hasCompleted = false;
        // _isLoadingVideo = false;
      });
      // 融合版：新媒体打开后重置广告防护状态
      _lastTrackedPosition = startAt ?? Duration.zero;
      _restoreAttempted = false;
      _expectedSeekPosition = null;
      _introSkipped = false;
      _outroTriggered = false;
      // widget.onReady?.call();
    } catch (error) {
      debugPrint('VideoPlayerWidget: failed to open media $error');
      if (mounted) {
        setState(() {
          _isLoadingVideo = false;
        });
      }
    }
  }

  void _setupPlayerListeners() {
    if (_player == null) {
      return;
    }
    _positionSubscription?.cancel();
    _playingSubscription?.cancel();
    _completedSubscription?.cancel();
    _durationSubscription?.cancel();

    _positionSubscription = _player!.stream.position.listen((pos) {
      // ===== 广告插入防护 =====
      if (_allowPositionRestore && !_restoreAttempted) {
        final expected = _expectedSeekPosition;
        if (expected != null) {
          // 等待外部登记的 seek 目标真正生效后，再恢复正常跟踪
          if ((pos - expected).inSeconds.abs() <= 2) {
            _expectedSeekPosition = null;
            _lastTrackedPosition = pos;
            // 恢复成功后稳定 30 秒，允许应对同集内下一次广告插入
            Future.delayed(const Duration(seconds: 30), () {
              if (mounted && !_playerDisposed) _restoreAttempted = false;
            });
          }
        } else if (_lastTrackedPosition > const Duration(seconds: 20) &&
            pos < const Duration(seconds: 3) &&
            (_player?.state.playing ?? false)) {
          // 播放中位置从 >20s 突然掉回开头，是 HLS 插播广告后 media_kit
          // 重新打开媒体的典型表现。自动恢复到广告前位置，避免"从头重播"。
          final restoreTo = _lastTrackedPosition;
          _restoreAttempted = true;
          _expectedSeekPosition = restoreTo;
          debugPrint('[广告防护] 检测到异常位置回退，恢复到 ${restoreTo.inSeconds}s');
          unawaited(_player!.seek(restoreTo));
          _lastTrackedPosition = Duration.zero;
          return; // 不通知进度保存，避免把错误位置写入播放记录
        } else {
          _lastTrackedPosition = pos;
        }
      }

      // ===== 片头/片尾自动跳过（移植自 OrionTV 的长处）=====
      final duration = _player?.state.duration ?? Duration.zero;
      if (duration > Duration.zero) {
        final intro = _introEndTime;
        if (intro != null && !_introSkipped && pos >= intro && pos < duration) {
          _introSkipped = true;
          debugPrint('[跳过片头] 跳到 ${intro.inSeconds}s');
          unawaited(_player!.seek(intro));
        }
        final outro = _outroStartTime;
        if (outro != null && !_outroTriggered && pos >= duration - outro) {
          _outroTriggered = true;
          widget.onOutroReached?.call();
        }
      }

      for (final listener in List<VoidCallback>.from(_progressListeners)) {
        try {
          listener();
        } catch (error) {
          debugPrint('VideoPlayerWidget: progress listener error $error');
        }
      }
    });

    _playingSubscription = _player!.stream.playing.listen((playing) {
      if (!mounted) return;
      // 记住播放状态：把当前播放/暂停状态持久化，供下次进入时决定是否自动续播
      UserDataService.saveWasPlaying(playing);
      // 融合版修复：不再在暂停时重置 _hasCompleted。
      // 广告插入期间的缓冲/暂停会让"完成"事件被重复触发，
      // 进而出现"回到开头重新播放"。完成标志只在媒体真正切换时重置。
      _pip.setup(PipOptions(
        autoEnterEnabled: playing,
        aspectRatioX: 16,
        aspectRatioY: 9,
        preferredContentWidth: 480,
        preferredContentHeight: 270,
        controlStyle: 2,
      ));
    });

    if (!widget.live) {
      _completedSubscription = _player!.stream.completed.listen((completed) {
        if (!mounted || !completed) return;

        final state = _player?.state;
        final pos = state?.position ?? Duration.zero;
        final dur = state?.duration ?? Duration.zero;

        // 融合版修复：HLS 插播的广告段结束时会误发 completed。
        // 只有真正播到片尾附近（剩余不超过 15 秒）才算本集完成，
        // 否则忽略，避免误跳集 / 从头重播。
        if (dur <= Duration.zero || dur - pos > const Duration(seconds: 15)) {
          debugPrint('[广告防护] 忽略疑似广告触发的完成事件 '
              'pos=${pos.inSeconds}s dur=${dur.inSeconds}s');
          return;
        }

        if (!_hasCompleted) {
          _hasCompleted = true;
          widget.onVideoCompleted?.call();
        }
      });
    }

    _durationSubscription = _player!.stream.duration.listen((duration) {
      if (!mounted) return;
      if (duration != Duration.zero) {
        if (_isLoadingVideo) {
          setState(() {
            _isLoadingVideo = false;
          });
        }
        widget.onReady?.call();
      }
    });
  }

  Future<void> _updateDataSource(
    String url, {
    Duration? startAt,
    Map<String, String>? headers,
  }) async {
    if (_playerDisposed) {
      return;
    }
    _currentUrl = url;
    if (headers != null) {
      _currentHeaders = headers;
    }

    if (_player == null) {
      await _initializePlayer();
      return;
    }

    setState(() {
      _isLoadingVideo = true;
    });

    try {
      final currentSpeed = _player!.state.rate;
      await _player!.open(
        Media(
          url,
          start: startAt,
          httpHeaders: _currentHeaders ?? const <String, String>{},
        ),
        play: true,
      );
      _playbackSpeed.value = currentSpeed;
      await _player!.setRate(currentSpeed);
      // 换源后重新应用音量增强
      await _applyVolumeBoost();
      if (mounted) {
        setState(() {
          _hasCompleted = false;
          // _isLoadingVideo = false;
        });
      }
      // 融合版：换源后重置广告防护状态，保留续播起点
      _lastTrackedPosition = startAt ?? Duration.zero;
      _restoreAttempted = false;
      _expectedSeekPosition = null;
      _introSkipped = false;
      _outroTriggered = false;
      // widget.onReady?.call();
    } catch (error) {
      debugPrint('VideoPlayerWidget: error while changing source $error');
      if (mounted) {
        setState(() {
          _isLoadingVideo = false;
        });
      }
    }
  }

  /// 用户通过控制条主动 seek 时登记目标位置，
  /// 防止被广告回退检测误判为"异常回退"而反向 seek。
  void _registerExpectedSeek(Duration position) {
    _expectedSeekPosition = position;
    _lastTrackedPosition = position;
  }

  void _addProgressListener(VoidCallback listener) {
    if (!_progressListeners.contains(listener)) {
      _progressListeners.add(listener);
    }
  }

  void _removeProgressListener(VoidCallback listener) {
    _progressListeners.remove(listener);
  }

  Future<void> _setPlaybackSpeed(double speed) async {
    _playbackSpeed.value = speed;
    await _player?.setRate(speed);
  }

  void _exitWebFullscreen() {
    _exitWebFullscreenCallback?.call();
  }

  void _setupPip() {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }
    _pip.setup(const PipOptions(
      autoEnterEnabled: true,
      aspectRatioX: 16,
      aspectRatioY: 9,
      preferredContentWidth: 480,
      preferredContentHeight: 270,
      controlStyle: 2,
    ));
  }

  void _registerPipObserver() {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }
    _pip.registerStateChangedObserver(PipStateChangedObserver(
      onPipStateChanged: (state, error) {
        if (!mounted) return;
        switch (state) {
          case PipState.pipStateStarted:
            debugPrint('PiP started successfully');
            if (mounted) {
              setState(() => _isPipMode = true);
              widget.onPipModeChanged?.call(true);
            }
            break;
          case PipState.pipStateStopped:
            debugPrint('PiP stopped');
            if (mounted) {
              setState(() {
                _isPipMode = false;
              });
              widget.onPipModeChanged?.call(false);
            }
            break;
          case PipState.pipStateFailed:
            debugPrint('PiP failed: $error');
            if (mounted) {
              setState(() => _isPipMode = false);
              widget.onPipModeChanged?.call(false);
            }
            break;
        }
      },
    ));
  }

  Future<void> _enterPipMode() async {
    debugPrint('_enterPipMode');
    try {
      var support = await _pip.isSupported();
      if (!support) {
        debugPrint('Device does not support PiP!');
        return;
      }
      await _player?.play();
      await _pip.start();
    } catch (e) {
      debugPrint('Failed to enter PiP mode: $e');
      _setupPip();
    }
  }

  Future<void> _externalDispose() async {
    if (!mounted || _playerDisposed) {
      return;
    }
    await _disposePlayer();
  }

  Future<void> _disposePlayer() async {
    if (_playerDisposed) {
      return;
    }
    _playerDisposed = true;
    _positionSubscription?.cancel();
    _playingSubscription?.cancel();
    _completedSubscription?.cancel();
    _durationSubscription?.cancel();
    _progressListeners.clear();
    await _player?.dispose();
    _player = null;
    _videoController = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (_player == null) {
      return;
    }
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
      case AppLifecycleState.resumed:
        break;
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (Platform.isAndroid || Platform.isIOS) {
      _pip.unregisterStateChangedObserver();
      _pip.dispose();
    }
    _disposePlayer();
    _playbackSpeed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: _isInitialized && _videoController != null
          ? Video(
              controller: _videoController!,
              controls: (state) {
                // 保存 VideoState 供 controller 主动查询/退出全屏
                _videoState = state;
                return widget.surface == VideoPlayerSurface.desktop
                    ? PCPlayerControls(
                        state: state,
                        player: _player!,
                        onBackPressed: widget.onBackPressed,
                        onNextEpisode: widget.onNextEpisode,
                        onPrevEpisode: widget.onPrevEpisode,
                        onUserSeek: _registerExpectedSeek,
                        onSetIntroEnd: widget.onSetIntroEnd,
                        onSetOutroStart: widget.onSetOutroStart,
                        onClearSkipPoints: widget.onClearSkipPoints,
                        onPause: widget.onPause,
                        videoUrl: _currentUrl ?? '',
                        isLastEpisode: widget.isLastEpisode,
                        isLoadingVideo: _isLoadingVideo,
                        videoTitle: widget.videoTitle,
                        currentEpisodeIndex: widget.currentEpisodeIndex,
                        totalEpisodes: widget.totalEpisodes,
                        sourceName: widget.sourceName,
                        onWebFullscreenChanged: widget.onWebFullscreenChanged,
                        onWideScreenChanged: widget.onWideScreenChanged,
                        onExitWebFullscreenCallbackReady: (callback) {
                          _exitWebFullscreenCallback = callback;
                        },
                        onExitFullScreen: widget.onExitFullScreen,
                        live: widget.live,
                        playbackSpeedListenable: _playbackSpeed,
                        onSetSpeed: _setPlaybackSpeed,
                        volumeBoost: _volumeBoost,
                        onSetVolumeBoost: _setVolumeBoost,
                        baseVolume: _baseVolume,
                        onSetBaseVolume: _setBaseVolume,
                      )
                    : MobilePlayerControls(
                        player: _player!,
                        state: state,
                        onControlsVisibilityChanged: (_) {},
                        onBackPressed: widget.onBackPressed,
                        onFullscreenChange: (_) {},
                        onNextEpisode: widget.onNextEpisode,
                        onPrevEpisode: widget.onPrevEpisode,
                        onUserSeek: _registerExpectedSeek,
                        onSetIntroEnd: widget.onSetIntroEnd,
                        onSetOutroStart: widget.onSetOutroStart,
                        onClearSkipPoints: widget.onClearSkipPoints,
                        onPause: widget.onPause,
                        videoUrl: _currentUrl ?? '',
                        isLastEpisode: widget.isLastEpisode,
                        isLoadingVideo: _isLoadingVideo,
                        onCastStarted: widget.onCastStarted,
                        videoTitle: widget.videoTitle,
                        currentEpisodeIndex: widget.currentEpisodeIndex,
                        totalEpisodes: widget.totalEpisodes,
                        sourceName: widget.sourceName,
                        onExitFullScreen: widget.onExitFullScreen,
                        live: widget.live,
                        playbackSpeedListenable: _playbackSpeed,
                        onSetSpeed: _setPlaybackSpeed,
                        onEnterPipMode: _enterPipMode,
                        isPipMode: _isPipMode,
                        volumeBoost: _volumeBoost,
                        onSetVolumeBoost: _setVolumeBoost,
                      );
              },
            )
          : const Center(
              child: CircularProgressIndicator(
                color: Colors.white,
              ),
            ),
    );
  }
}
