import '../../data/models/media/download_link.dart';

const List<String> knownQualities = [
  '2160p',
  '1080p',
  '720p',
  '480p',
  '360p',
];

/// Extracts a normalized resolution token such as `2160p`, `4K`, `1080p`,
/// `720p`, `480p`, or `360p` from a quality label.
String? extractResolutionToken(String quality) {
  final match = RegExp(
    r'\b(2160p|1440p|1080p|720p|480p|360p|4k)\b',
    caseSensitive: false,
  ).firstMatch(quality);
  if (match == null) return null;
  final token = match.group(1)!.toLowerCase();
  if (token == '4k') return '4K';
  return token;
}

/// Parses the vertical resolution height (e.g. `1080`, `720`, `2160` for `4K`).
int? parseQualityHeight(String quality) {
  final lower = quality.toLowerCase();
  if (RegExp(r'\b(2160p?|4k|uhd)\b').hasMatch(lower)) return 2160;
  final match = RegExp(r'\b(\d{3,4})p\b').firstMatch(lower);
  if (match != null) return int.tryParse(match.group(1)!);
  return null;
}

final RegExp _tenBitRegex = RegExp(
  r'\b10\s*[-]?\s*bit\b|10bit',
  caseSensitive: false,
);

bool _isTenBitQuality(String quality) => _tenBitRegex.hasMatch(quality);

/// Picks the 10-bit option from [candidates] if any exist, otherwise the first.
String _preferTenBit(List<String> candidates) {
  for (final option in candidates) {
    if (_isTenBitQuality(option)) return option;
  }
  return candidates.first;
}

/// Matches [preferred] against [available]:
/// 1. Exact case-insensitive match (prefers 10-bit if multiple share the same resolution).
/// 2. Normalized resolution token match (silently prioritizes 10-bit).
/// 3. Highest available quality strictly lower than preferred height (silently prioritizes 10-bit).
/// 4. Lowest available quality strictly higher than preferred height (silently prioritizes 10-bit).
/// 5. Fallback to `available.first`.
String? matchPreferredQuality(List<String> available, String? preferred) {
  if (available.isEmpty) return null;
  if (preferred == null || preferred.trim().isEmpty) {
    return available.first;
  }

  final needle = preferred.trim().toLowerCase();
  for (final option in available) {
    if (option.trim().toLowerCase() == needle) {
      return option;
    }
  }

  final needleToken = extractResolutionToken(needle) ?? needle;
  final lowerToken = needleToken.toLowerCase();
  final tokenMatches = <String>[];
  for (final option in available) {
    final lowerOpt = option.toLowerCase();
    final optToken = extractResolutionToken(option)?.toLowerCase();
    if (optToken == lowerToken || lowerOpt.startsWith(lowerToken)) {
      tokenMatches.add(option);
    }
  }
  if (tokenMatches.isNotEmpty) {
    return _preferTenBit(tokenMatches);
  }

  final targetHeight = parseQualityHeight(preferred);
  if (targetHeight != null) {
    final withHeights = <(String option, int height)>[];
    for (final option in available) {
      final h = parseQualityHeight(option);
      if (h != null) withHeights.add((option, h));
    }
    if (withHeights.isNotEmpty) {
      final lower = withHeights.where((e) => e.$2 < targetHeight).toList()
        ..sort((a, b) => b.$2.compareTo(a.$2));
      if (lower.isNotEmpty) {
        final bestHeight = lower.first.$2;
        final atBest = lower
            .where((e) => e.$2 == bestHeight)
            .map((e) => e.$1)
            .toList();
        return _preferTenBit(atBest);
      }

      final higher = withHeights.where((e) => e.$2 > targetHeight).toList()
        ..sort((a, b) => a.$2.compareTo(b.$2));
      if (higher.isNotEmpty) {
        final bestHeight = higher.first.$2;
        final atBest = higher
            .where((e) => e.$2 == bestHeight)
            .map((e) => e.$1)
            .toList();
        return _preferTenBit(atBest);
      }
    }
  }

  return available.first;
}

String _audioTypeLabel(String type) {
  switch (type) {
    case 'dubbed':
      return 'دوبله';
    case 'subtitle':
      return 'زیرنویس';
    case 'none':
      return 'بدون زیرنویس';
    case 'audio':
      return 'صوت دوبله';
    default:
      return type;
  }
}

/// Picks the best [DownloadLink] from [links] honoring [preferredAudioType]
/// and [preferredQuality] with the fallback ladder from [matchPreferredQuality].
DownloadLink? pickBestLink(
  List<DownloadLink> links, {
  String? preferredAudioType,
  String? preferredQuality,
}) {
  if (links.isEmpty) return null;

  List<DownloadLink> pool = links;
  if (preferredAudioType != null && preferredAudioType.trim().isNotEmpty) {
    final needle = preferredAudioType.trim().toLowerCase();
    final matchedType = links.where((l) {
      final raw = l.type.trim().toLowerCase();
      final label = _audioTypeLabel(l.type).trim().toLowerCase();
      return raw == needle || label == needle;
    }).toList();
    if (matchedType.isNotEmpty) {
      pool = matchedType;
    }
  }

  final qualities = pool.map((l) => l.quality).toList();
  final bestQuality = matchPreferredQuality(qualities, preferredQuality);
  if (bestQuality == null) return pool.first;

  return pool.firstWhere(
    (l) => l.quality == bestQuality,
    orElse: () => pool.first,
  );
}
