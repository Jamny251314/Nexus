import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:open_filex/open_filex.dart';

class VersionService {
  static const String githubRepoUrl = 'https://github.com/Jamny251314/Nexus';
  static const String githubApiUrl = 'https://api.github.com/repos/Jamny251314/Nexus/releases/latest';
  static const String _lastCheckKey = 'last_version_check';
  static const String _dismissedVersionKey = 'dismissed_version';
  static const String _autoUpdateEnabledKey = 'auto_update_enabled';
  static const String _autoDownloadKey = 'auto_download_update';

  /// 检查是否有新版本
  static Future<VersionInfo?> checkForUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      final response = await http.get(
        Uri.parse(githubApiUrl),
        headers: {
          'Accept': 'application/vnd.github.v3+json',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final tagName = data['tag_name'] as String;
        final latestVersion = tagName.startsWith('v') ? tagName.substring(1) : tagName;
        final releaseNotes = data['body'] as String? ?? '';

        // 解析 Release 附件（name + 下载链接）
        final List<ReleaseAsset> assets = [];
        final rawAssets = data['assets'] as List<dynamic>? ?? [];
        for (final a in rawAssets) {
          if (a is Map<String, dynamic>) {
            assets.add(ReleaseAsset(
              name: a['name'] as String? ?? '',
              downloadUrl: a['browser_download_url'] as String? ?? '',
              size: (a['size'] as num?)?.toInt() ?? 0,
            ));
          }
        }

        if (_isNewerVersion(currentVersion, latestVersion)) {
          return VersionInfo(
            currentVersion: currentVersion,
            latestVersion: latestVersion,
            releaseNotes: releaseNotes,
            assets: assets,
          );
        }
      }

      return null;
    } catch (e) {
      print('检查版本更新失败: $e');
      return null;
    }
  }

  /// 获取 GitHub Release 页面 URL
  static String getReleaseUrl(String version) {
    return '$githubRepoUrl/releases/tag/v$version';
  }

  /// 根据当前平台与架构，从 Release 附件中选择最合适的安装包
  static ReleaseAsset? pickAsset(VersionInfo info, {bool arm64 = true}) {
    if (info.assets.isEmpty) return null;
    String keyword;
    if (Platform.isAndroid) {
      keyword = arm64 ? 'armv8.apk' : 'armv7a.apk';
    } else if (Platform.isWindows) {
      keyword = 'windows-x64-portable.zip';
    } else if (Platform.isMacOS) {
      keyword = arm64 ? 'macos-arm64.dmg' : 'macos-x86_64.dmg';
    } else {
      return null;
    }
    // 精确匹配优先，退化到包含匹配
    for (final asset in info.assets) {
      if (asset.name.endsWith(keyword)) return asset;
    }
    for (final asset in info.assets) {
      if (asset.name.contains(keyword.replaceAll('.apk', '').replaceAll('.zip', '').replaceAll('.dmg', ''))) {
        return asset;
      }
    }
    return null;
  }

  /// 下载安装包到下载目录，返回本地文件路径。
  /// [onProgress] 回调进度 0.0~1.0。
  static Future<String> downloadAsset(
    ReleaseAsset asset, {
    void Function(double progress)? onProgress,
  }) async {
    Directory dir;
    try {
      dir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    } catch (_) {
      dir = await getApplicationDocumentsDirectory();
    }
    final savePath = '${dir.path}${Platform.pathSeparator}${asset.name}';
    // 清理旧安装包，避免残留文件导致安装器读取失败
    final oldFile = File(savePath);
    if (oldFile.existsSync()) {
      try {
        oldFile.deleteSync();
      } catch (_) {}
    }
    final dio = Dio();
    await dio.download(
      asset.downloadUrl,
      savePath,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress?.call(received / total);
        }
      },
      options: Options(
        headers: {'Accept': 'application/octet-stream'},
        followRedirects: true,
        validateStatus: (status) => status != null && status < 400,
      ),
    );
    return savePath;
  }

  /// 安装已下载的更新包。
  /// - Android：拉起系统 APK 安装器（需固定签名才能覆盖安装）
  /// - Windows：解压 portable zip，等待当前进程退出后覆盖文件并重启应用
  /// - macOS：挂载 DMG，由用户拖入 Applications 覆盖
  static Future<OpenResult?> installUpdate(String filePath) async {
    if (Platform.isWindows && filePath.toLowerCase().endsWith('.zip')) {
      await _applyWindowsUpdate(filePath);
      return null;
    }
    return OpenFilex.open(filePath);
  }

  /// Windows 便携版自动更新：解压 -> 等旧进程退出 -> 覆盖 -> 重启
  static Future<void> _applyWindowsUpdate(String zipPath) async {
    final appDir = File(Platform.resolvedExecutable).parent;
    final stagingDir =
        Directory('${appDir.path}${Platform.pathSeparator}_nexus_update');
    if (stagingDir.existsSync()) {
      try {
        stagingDir.deleteSync(recursive: true);
      } catch (_) {}
    }
    stagingDir.createSync(recursive: true);

    final escapedZip = zipPath.replaceAll("'", "''");
    final escapedStaging = stagingDir.path.replaceAll("'", "''");
    final extract = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      "Expand-Archive -LiteralPath '$escapedZip' -DestinationPath '$escapedStaging' -Force",
    ]);
    if (extract.exitCode != 0) {
      throw Exception('解压更新包失败: ${extract.stderr}');
    }

    final batPath =
        '${appDir.path}${Platform.pathSeparator}_nexus_apply_update.bat';
    final bat = '''
@echo off
set "APP_DIR=${appDir.path}"
:wait
tasklist /FI "IMAGENAME eq nexus.exe" 2>NUL | find /I "nexus.exe" >NUL
if not errorlevel 1 (ping -n 2 127.0.0.1 >NUL & goto wait)
xcopy /E /Y /Q "%APP_DIR%\\_nexus_update\\*" "%APP_DIR%\\"
rd /S /Q "%APP_DIR%\\_nexus_update"
start "" "%APP_DIR%\\nexus.exe"
del /F /Q "%~f0"
''';
    File(batPath).writeAsStringSync(bat);
    await Process.start('cmd', ['/c', batPath], runInShell: false);
  }

  /// 比较版本号，判断是否有新版本
  static bool _isNewerVersion(String current, String latest) {
    final currentParts = current.split('.').map(int.parse).toList();
    final latestParts = latest.split('.').map(int.parse).toList();

    for (int i = 0; i < 3; i++) {
      final currentPart = i < currentParts.length ? currentParts[i] : 0;
      final latestPart = i < latestParts.length ? latestParts[i] : 0;

      if (latestPart > currentPart) return true;
      if (latestPart < currentPart) return false;
    }

    return false;
  }

  /// 检查是否应该显示更新提示（避免频繁提示）
  static Future<bool> shouldShowUpdatePrompt(String version) async {
    final prefs = await SharedPreferences.getInstance();

    final dismissedVersion = prefs.getString(_dismissedVersionKey);
    if (dismissedVersion == version) {
      return false;
    }

    final lastCheck = prefs.getInt(_lastCheckKey) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final dayInMs = 24 * 60 * 60 * 1000;

    if (now - lastCheck < dayInMs) {
      return false;
    }

    await prefs.setInt(_lastCheckKey, now);
    return true;
  }

  /// 标记用户已忽略某个版本
  static Future<void> dismissVersion(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dismissedVersionKey, version);
  }

  /// 自动更新开关（默认开启：启动时后台检查新版本）
  static Future<bool> isAutoUpdateEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_autoUpdateEnabledKey) ?? true;
  }

  static Future<void> setAutoUpdateEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoUpdateEnabledKey, enabled);
  }

  /// 自动下载安装包开关（默认关闭，避免静默消耗流量）
  static Future<bool> isAutoDownloadEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_autoDownloadKey) ?? false;
  }

  static Future<void> setAutoDownloadEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoDownloadKey, enabled);
  }

  /// 后台自动检查并执行可选的自动下载，返回是否需要弹出更新提示。
  /// 手动「检查更新」仍走 checkForUpdate + UpdateDialog，不受节流影响。
  static Future<VersionInfo?> autoCheckAndDownload() async {
    if (!await isAutoUpdateEnabled()) return null;
    final info = await checkForUpdate();
    if (info == null) return null;
    if (!await shouldShowUpdatePrompt(info.latestVersion)) return null;
    if (await isAutoDownloadEnabled()) {
      final asset = pickAsset(info);
      if (asset != null) {
        try {
          await downloadAsset(asset);
        } catch (e) {
          print('自动下载更新包失败: $e');
        }
      }
    }
    return info;
  }

  /// 清除忽略记录（用于测试或重置）
  static Future<void> clearDismissedVersion() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_dismissedVersionKey);
  }
}

class ReleaseAsset {
  final String name;
  final String downloadUrl;
  final int size;

  ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.size,
  });
}

class VersionInfo {
  final String currentVersion;
  final String latestVersion;
  final String releaseNotes;
  final List<ReleaseAsset> assets;

  VersionInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseNotes,
    this.assets = const [],
  });
}
