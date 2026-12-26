import 'dart:convert';

import 'package:html/parser.dart' as html_parser;

import '../../data/models/api/series_box.dart';
import '../../data/models/media/cast.dart';
import '../../data/models/media/download_link.dart';
import '../constants/app_constants.dart';
import '../utils/utils.dart';

SeriesBox? parseSeriesBox(String html) {
  final scriptRegex = RegExp(
    r'''<script[^>]*type=["']application/json["'][^>]*>([\s\S]*?)</script>''',
    caseSensitive: false,
  );

  Map<String, dynamic>? boxJson;
  for (final match in scriptRegex.allMatches(html)) {
    final raw = match.group(1)?.trim();
    if (raw == null || raw.isEmpty) continue;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded.containsKey('seasons')) {
        boxJson = Map<String, dynamic>.from(decoded);
        break;
      }
    } catch (_) {
      // Ignore unrelated JSON script tags.
    }
  }

  if (boxJson == null) return null;

  final labelsByIndex = <int, String>{};
  final buttonRegex = RegExp(
    r'''<button[^>]*class="[^"]*fdl-season[^"]*"[^>]*data-season="(\d+)"[^>]*>([\s\S]*?)</button>''',
    caseSensitive: false,
  );
  for (final match in buttonRegex.allMatches(html)) {
    final idx = int.tryParse(match.group(1) ?? '');
    if (idx == null) continue;
    final inner = match.group(2) ?? '';
    final stripped = inner.replaceAll(RegExp(r'<[^>]*>'), ' ');
    final normalized = persianToLatinDigits(decodeEntities(stripped))
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (normalized.isNotEmpty) {
      labelsByIndex[idx] = normalized;
    }
  }

  final rawSeasons = boxJson['seasons'];
  final seasonCount = rawSeasons is List ? rawSeasons.length : 0;
  final seasonLabels = List<String>.generate(
    seasonCount,
    (i) => labelsByIndex[i] ?? 'فصل ${i + 1}',
  );

  return SeriesBox.fromJson(boxJson, seasonLabels: seasonLabels);
}

({List<DownloadLink> links, int? runtimeMinutes}) parseMovieBox(String html) {
  final document = html_parser.parse(html);
  final fdl = document.querySelector('div.fdl');
  if (fdl == null) {
    return (links: const <DownloadLink>[], runtimeMinutes: null);
  }

  int? runtimeMinutes;
  final runtimeText = fdl.querySelector('p.fdl-info b')?.text;
  if (runtimeText != null && runtimeText.trim().isNotEmpty) {
    final latin = persianToLatinDigits(runtimeText);
    final match = RegExp(r'\d+').firstMatch(latin);
    if (match != null) {
      runtimeMinutes = int.tryParse(match.group(0)!);
    }
  }

  final links = <DownloadLink>[];
  final lists = fdl.querySelectorAll('div.fdl-list[id^="fdl-p-"]');
  for (final listEl in lists) {
    final id = listEl.attributes['id'] ?? '';
    final suffix = id.replaceFirst('fdl-p-', '').trim().toLowerCase();
    final String linkType;
    if (suffix == 'dub') {
      linkType = 'dubbed';
    } else if (suffix == 'sub') {
      linkType = 'subtitle';
    } else if (suffix == 'more') {
      linkType = 'audio';
    } else {
      linkType = suffix.isNotEmpty ? suffix : 'subtitle';
    }

    final qualitySections = listEl.querySelectorAll('section.fdl-q');
    for (final section in qualitySections) {
      final q = (section.querySelector('h3.fdl-qname span')?.text ??
              section.querySelector('h3.fdl-qname')?.text ??
              '')
          .trim();

      final rows = section.querySelectorAll('div.fdl-row');
      for (final row in rows) {
        final rawSpec = row.querySelector('.fdl-spec')?.text ?? '';
        final spec = rawSpec
            .replaceAll('·', ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();

        final rawUrl = row.querySelector('a.fdl-main')?.attributes['href'] ?? '';
        final url = decodeEntities(rawUrl).trim();
        if (url.isEmpty) continue;

        final rawKm = row.querySelector('button[data-km]')?.attributes['data-km'];
        final kmLink = rawKm != null && rawKm.trim().isNotEmpty
            ? decodeEntities(rawKm).trim()
            : url;

        final sizeText = row.querySelector('.fdl-size')?.text.trim();
        final quality = '$q $spec'.trim();

        links.add(
          DownloadLink(
            type: linkType,
            quality: quality.isNotEmpty ? quality : 'unknown',
            spec: spec.isNotEmpty ? spec : null,
            url: url,
            kmLink: kmLink,
            sizeText: sizeText != null && sizeText.isNotEmpty ? sizeText : null,
          ),
        );
      }
    }
  }

  return (links: links, runtimeMinutes: runtimeMinutes);
}

List<Cast> parseCredits(String html) {
  final document = html_parser.parse(html);
  final sections = document.querySelectorAll('section[data-group]');
  final cast = <Cast>[];
  final seen = <String>{};

  for (final section in sections) {
    final group = (section.attributes['data-group'] ?? '').trim();
    final roleFallback = _roleLabel(group);
    final cards = section.querySelectorAll('a.fmc-card');

    for (final card in cards) {
      final name = card.querySelector('b')?.text.trim() ?? '';
      if (name.isEmpty) continue;

      final roleText = card.querySelector('small')?.text.trim();
      final role = roleText != null && roleText.isNotEmpty ? roleText : roleFallback;

      final dedupeKey = '$group|$name';
      if (!seen.add(dedupeKey)) continue;

      final imgSrc = card.querySelector('img')?.attributes['src'];
      final resolvedImg = imgSrc != null && imgSrc.trim().isNotEmpty
          ? resolveImage(imgSrc)
          : null;

      final rawHref = card.attributes['href']?.trim();
      String? personUrl;
      if (rawHref != null && rawHref.isNotEmpty) {
        personUrl = rawHref.startsWith('http://') ||
                rawHref.startsWith('https://')
            ? rawHref
            : '${AppConstants.baseurl}${rawHref.startsWith('/') ? rawHref : '/$rawHref'}';
      }

      cast.add(
        Cast(
          name: decodeEntities(name),
          role: role != null && role.isNotEmpty ? decodeEntities(role) : null,
          imageUrl: resolvedImg != null && resolvedImg.isNotEmpty ? resolvedImg : null,
          url: personUrl,
        ),
      );
    }
  }

  return cast;
}

String? parseBackdropUrl(String html) {
  final imgRegex = RegExp(
    r'''<img\b[^>]*class=["'][^"']*mb-coverimg[^"']*["'][^>]*>''',
    caseSensitive: false,
  );
  final match = imgRegex.firstMatch(html);
  if (match == null) return null;
  final tag = match.group(0)!;

  final lazyMatch = RegExp(
    r'''data-splide-lazy=["']([^"']+)["']''',
    caseSensitive: false,
  ).firstMatch(tag);
  final srcMatch = RegExp(
    r'''\bsrc=["']([^"']+)["']''',
    caseSensitive: false,
  ).firstMatch(tag);

  final raw = lazyMatch?.group(1) ?? srcMatch?.group(1);
  if (raw == null || raw.trim().isEmpty) return null;
  final resolved = resolveImage(decodeEntities(raw).trim());
  return resolved.isNotEmpty ? resolved : null;
}

String? _roleLabel(String group) {
  switch (group) {
    case 'star':
      return 'ستاره';
    case 'actor':
      return 'بازیگر';
    case 'director':
      return 'کارگردان';
    case 'writer':
      return 'نویسنده';
    case 'producer':
      return 'تهیه‌کننده';
    case 'composer':
      return 'آهنگساز';
    case 'cinematographer':
      return 'فیلم‌بردار';
    case 'editor':
      return 'تدوینگر';
    case 'creator':
      return 'سازنده';
    default:
      return group.isNotEmpty ? group : null;
  }
}
