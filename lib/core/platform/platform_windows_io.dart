import 'dart:io';

import 'platform_models.dart';

class _KnownWindowsPlayer {
  final String id;
  final String label;
  final String exeName;
  final List<String> relativePaths;

  const _KnownWindowsPlayer({
    required this.id,
    required this.label,
    required this.exeName,
    required this.relativePaths,
  });
}

const List<_KnownWindowsPlayer> _knownPlayers = [
  _KnownWindowsPlayer(
    id: 'win.vlc',
    label: 'VLC Media Player',
    exeName: 'vlc.exe',
    relativePaths: [
      r'VideoLAN\VLC\vlc.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.mpc-hc',
    label: 'MPC-HC',
    exeName: 'mpc-hc64.exe',
    relativePaths: [
      r'MPC-HC\mpc-hc64.exe',
      r'K-Lite Codec Pack\MPC-HC64\mpc-hc64.exe',
      r'MPC-HC\mpc-hc.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.mpc-be',
    label: 'MPC-BE',
    exeName: 'mpc-be64.exe',
    relativePaths: [
      r'MPC-BE x64\mpc-be64.exe',
      r'MPC-BE\mpc-be64.exe',
      r'MPC-BE\mpc-be.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.potplayer',
    label: 'PotPlayer',
    exeName: 'PotPlayerMini64.exe',
    relativePaths: [
      r'DAUM\PotPlayer\PotPlayerMini64.exe',
      r'DAUM\PotPlayer\PotPlayerMini.exe',
      r'DAUM\PotPlayer\PotPlayer64.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.mpv',
    label: 'mpv',
    exeName: 'mpv.exe',
    relativePaths: [
      r'mpv\mpv.exe',
      r'Programs\mpv\mpv.exe',
    ],
  ),
];

List<String> _baseRoots() {
  final roots = <String>[];
  for (final envKey in ['ProgramFiles', 'ProgramFiles(x86)', 'LOCALAPPDATA']) {
    final val = Platform.environment[envKey];
    if (val != null && val.trim().isNotEmpty) {
      roots.add(val.trim());
    }
  }
  return roots;
}

Future<String?> _findViaRegistry(String exeName) async {
  try {
    final res = await Process.run(
      'reg',
      [
        'query',
        r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\' + exeName,
        '/ve',
      ],
    );
    if (res.exitCode == 0) {
      final out = res.stdout.toString();
      final match = RegExp(r'REG_SZ\s+(.+)$', multiLine: true).firstMatch(out);
      final candidate = match?.group(1)?.trim().replaceAll('"', '');
      if (candidate != null &&
          candidate.isNotEmpty &&
          File(candidate).existsSync()) {
        return candidate;
      }
    }
  } catch (_) {}
  return null;
}

Future<String?> _findViaWhere(String exeName) async {
  try {
    final res = await Process.run('where', [exeName]);
    if (res.exitCode == 0) {
      final lines = res.stdout
          .toString()
          .split(RegExp(r'[\r\n]+'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty);
      for (final line in lines) {
        if (File(line).existsSync()) return line;
      }
    }
  } catch (_) {}
  return null;
}

Future<Map<String, String>> _discoverPlayerPaths() async {
  final found = <String, String>{};
  final roots = _baseRoots();

  for (final player in _knownPlayers) {
    String? exePath;
    for (final root in roots) {
      for (final rel in player.relativePaths) {
        final full = '$root${Platform.pathSeparator}$rel';
        if (File(full).existsSync()) {
          exePath = full;
          break;
        }
      }
      if (exePath != null) break;
    }

    exePath ??= await _findViaRegistry(player.exeName);
    exePath ??= await _findViaWhere(player.exeName);

    if (exePath != null) {
      found[player.id] = exePath;
    }
  }

  return found;
}

Future<List<ScannedPlayer>> scanWindowsVideoPlayers() async {
  if (!Platform.isWindows) return const [];
  final map = await _discoverPlayerPaths();
  final result = <ScannedPlayer>[];
  for (final player in _knownPlayers) {
    if (map.containsKey(player.id)) {
      result.add(ScannedPlayer(id: player.id, label: player.label));
    }
  }
  return result;
}

Future<OpenVideoResult> openWindowsVideo(
  String urlOrPath, {
  String? playerId,
}) async {
  if (!Platform.isWindows) return OpenVideoResult.noPlayer;
  final trimmed = urlOrPath.trim();
  if (trimmed.isEmpty) return OpenVideoResult.error;

  final isRemote = trimmed.startsWith('http://') ||
      trimmed.startsWith('https://');
  final map = await _discoverPlayerPaths();

  String? exePath;
  if (playerId != null && playerId.isNotEmpty) {
    exePath = map[playerId];
    if (exePath == null) {
      if (File(playerId).existsSync()) {
        exePath = playerId;
      } else {
        return OpenVideoResult.notFound;
      }
    }
  } else if (map.isNotEmpty) {
    exePath = map.values.first;
  }

  if (exePath != null) {
    try {
      await Process.start(
        exePath,
        [trimmed],
        mode: ProcessStartMode.detached,
      );
      return OpenVideoResult.ok;
    } catch (_) {
      return OpenVideoResult.error;
    }
  }

  // No known player detected: allow OS shell handler for local files only.
  if (!isRemote) {
    try {
      await Process.start(
        'cmd',
        ['/c', 'start', '', trimmed],
        mode: ProcessStartMode.detached,
      );
      return OpenVideoResult.ok;
    } catch (_) {
      return OpenVideoResult.error;
    }
  }

  // Never fall back to browser for remote video URLs on Windows.
  return OpenVideoResult.noPlayer;
}
