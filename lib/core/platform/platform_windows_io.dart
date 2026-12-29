import 'dart:io';

import 'platform_models.dart';

class _KnownWindowsPlayer {
  final String id;
  final String label;
  final List<String> exeNames;
  final List<String> relativePaths;

  const _KnownWindowsPlayer({
    required this.id,
    required this.label,
    required this.exeNames,
    required this.relativePaths,
  });
}

const List<_KnownWindowsPlayer> _knownPlayers = [
  _KnownWindowsPlayer(
    id: 'win.vlc',
    label: 'VLC Media Player',
    exeNames: ['vlc.exe'],
    relativePaths: [
      r'VideoLAN\VLC\vlc.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.mpc-hc',
    label: 'MPC-HC',
    exeNames: ['mpc-hc64.exe', 'mpc-hc.exe'],
    relativePaths: [
      r'MPC-HC\mpc-hc64.exe',
      r'K-Lite Codec Pack\MPC-HC64\mpc-hc64.exe',
      r'MPC-HC\mpc-hc.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.mpc-be',
    label: 'MPC-BE',
    exeNames: ['mpc-be64.exe', 'mpc-be.exe'],
    relativePaths: [
      r'MPC-BE x64\mpc-be64.exe',
      r'MPC-BE\mpc-be64.exe',
      r'MPC-BE\mpc-be.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.potplayer',
    label: 'PotPlayer',
    exeNames: ['PotPlayerMini64.exe', 'PotPlayerMini.exe', 'PotPlayer64.exe'],
    relativePaths: [
      r'DAUM\PotPlayer\PotPlayerMini64.exe',
      r'DAUM\PotPlayer\PotPlayerMini.exe',
      r'DAUM\PotPlayer\PotPlayer64.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.kmplayer',
    label: 'KMPlayer',
    exeNames: ['KMPlayer64.exe', 'KMPlayer.exe'],
    relativePaths: [
      r'KMPlayer 64X\KMPlayer64.exe',
      r'KMPlayer\KMPlayer64.exe',
      r'KMPlayer\KMPlayer.exe',
      r'The KMPlayer\KMPlayer.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.mpv',
    label: 'mpv',
    exeNames: ['mpv.exe'],
    relativePaths: [
      r'mpv\mpv.exe',
      r'Programs\mpv\mpv.exe',
    ],
  ),
  _KnownWindowsPlayer(
    id: 'win.wmplayer',
    label: 'Windows Media Player (Legacy)',
    exeNames: ['wmplayer.exe'],
    relativePaths: [
      r'Windows Media Player\wmplayer.exe',
    ],
  ),
];

List<String> _baseRoots() {
  final roots = <String>[];
  for (final envKey in [
    'ProgramFiles',
    'ProgramFiles(x86)',
    'LOCALAPPDATA',
    'SystemDrive',
  ]) {
    final val = Platform.environment[envKey];
    if (val != null && val.trim().isNotEmpty) {
      roots.add(val.trim());
    }
  }
  return roots;
}

bool _exeExists(String path) {
  if (File(path).existsSync()) return true;
  final type = FileSystemEntity.typeSync(path, followLinks: false);
  return type == FileSystemEntityType.file ||
      type == FileSystemEntityType.link;
}

Future<String?> _findViaRegistry(String exeName) async {
  final keys = [
    r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\' + exeName,
    r'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\' + exeName,
  ];
  for (final key in keys) {
    try {
      final res = await Process.run('reg', ['query', key, '/ve']);
      if (res.exitCode == 0) {
        final out = res.stdout.toString();
        final match = RegExp(r'REG_SZ\s+(.+)$', multiLine: true).firstMatch(out);
        final candidate = match?.group(1)?.trim().replaceAll('"', '');
        if (candidate != null && candidate.isNotEmpty && _exeExists(candidate)) {
          return candidate;
        }
      }
    } catch (_) {}
  }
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
        if (_exeExists(line)) return line;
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
        if (_exeExists(full)) {
          exePath = full;
          break;
        }
      }
      if (exePath != null) break;
    }

    if (exePath == null) {
      for (final exe in player.exeNames) {
        exePath = await _findViaRegistry(exe);
        if (exePath != null) break;
      }
    }
    if (exePath == null) {
      for (final exe in player.exeNames) {
        exePath = await _findViaWhere(exe);
        if (exePath != null) break;
      }
    }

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
      if (_exeExists(playerId)) {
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
      try {
        await Process.start(
          exePath,
          [trimmed],
          mode: ProcessStartMode.detached,
          runInShell: true,
        );
        return OpenVideoResult.ok;
      } catch (_) {
        return OpenVideoResult.error;
      }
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
