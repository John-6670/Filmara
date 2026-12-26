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

/// Matches [preferred] against [available] using exact match first, then
/// normalized resolution token match, and finally falling back to the first
/// available option.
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
  for (final option in available) {
    final lowerOpt = option.toLowerCase();
    final optToken = extractResolutionToken(option)?.toLowerCase();
    if (optToken == lowerToken || lowerOpt.startsWith(lowerToken)) {
      return option;
    }
  }

  return available.first;
}
