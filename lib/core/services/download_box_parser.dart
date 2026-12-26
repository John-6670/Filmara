import 'dart:convert';

import 'package:html/parser.dart' as html_parser;

import '../../data/models/api/series_box.dart';
import '../../data/models/media/cast.dart';
import '../../data/models/media/download_link.dart';
import '../../data/models/media/media.dart';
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

String? _normalizeTrailerUrl(String? raw) {
  if (raw == null) return null;
  final cleaned = decodeEntities(raw).trim();
  if (cleaned.isEmpty) return null;
  final lower = cleaned.toLowerCase();
  if (!lower.contains('.mp4') && !lower.contains('.m3u8')) {
    return null;
  }
  if (cleaned.startsWith('http://') || cleaned.startsWith('https://')) {
    return cleaned;
  }
  if (cleaned.startsWith('//')) {
    return 'https:$cleaned';
  }
  if (cleaned.startsWith('/wp-content/')) {
    return resolveImage(cleaned);
  }
  final path = cleaned.startsWith('/') ? cleaned : '/$cleaned';
  return '${AppConstants.baseurl}$path';
}

/// Extracts a direct playable `.mp4` or `.m3u8` trailer URL from F2M page HTML.
String? parseTrailerUrl(String html) {
  if (html.trim().isEmpty) return null;

  try {
    final document = html_parser.parse(html);

    // 1. <video> / <source> inside trailer containers or data-trailer/data-video attrs
    for (final el in document.querySelectorAll(
      '[id], [class], [data-trailer], [data-video]',
    )) {
      final idLower = (el.attributes['id'] ?? '').toLowerCase();
      final clsLower = (el.attributes['class'] ?? '').toLowerCase();
      final hasTrailerAttr = el.attributes.containsKey('data-trailer') ||
          el.attributes.containsKey('data-video');
      if (!hasTrailerAttr &&
          !idLower.contains('trailer') &&
          !clsLower.contains('trailer')) {
        continue;
      }
      for (final attr in ['data-trailer', 'data-video', 'data-src', 'src', 'href']) {
        final candidate = _normalizeTrailerUrl(el.attributes[attr]);
        if (candidate != null) return candidate;
      }
      for (final video in el.querySelectorAll('video, source')) {
        for (final attr in ['src', 'data-src']) {
          final candidate = _normalizeTrailerUrl(video.attributes[attr]);
          if (candidate != null) return candidate;
        }
      }
    }

    // Any <video> / <source> with direct stream
    for (final video in document.querySelectorAll('video, video source')) {
      for (final attr in ['src', 'data-src']) {
        final candidate = _normalizeTrailerUrl(video.attributes[attr]);
        if (candidate != null) return candidate;
      }
    }

    // 2. Anchor / button attributes referencing .mp4 / .m3u8
    final linkElements = document.querySelectorAll('a[href], button[data-url], button[data-src], button[data-km]');
    String? fallbackLink;
    for (final el in linkElements) {
      final cls = (el.attributes['class'] ?? '').toLowerCase();
      final id = (el.attributes['id'] ?? '').toLowerCase();
      final text = el.text.toLowerCase();
      final isTrailerHint = cls.contains('trailer') ||
          id.contains('trailer') ||
          text.contains('trailer') ||
          text.contains('تریلر');
      for (final attr in ['href', 'data-url', 'data-src', 'data-km']) {
        final candidate = _normalizeTrailerUrl(el.attributes[attr]);
        if (candidate != null) {
          if (isTrailerHint) return candidate;
          fallbackLink ??= candidate;
        }
      }
    }
    if (fallbackLink != null) return fallbackLink;

    // 3. JSON-LD VideoObject contentUrl
    for (final script in document.querySelectorAll('script[type="application/ld+json"]')) {
      final raw = script.text.trim();
      if (raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        final found = _findVideoContentUrl(decoded);
        if (found != null) return found;
      } catch (_) {
        // Ignore malformed JSON-LD blocks.
      }
    }

    // 4. Inline script variables referencing trailer stream URLs
    final inlineRegex = RegExp(
      r'''trailer[^"'=\n]{0,30}[:=]\s*["']([^"']+\.(?:mp4|m3u8)(?:\?[^"']*)?)["']''',
      caseSensitive: false,
    );
    final inlineMatch = inlineRegex.firstMatch(html);
    if (inlineMatch != null) {
      final candidate = _normalizeTrailerUrl(inlineMatch.group(1));
      if (candidate != null) return candidate;
    }
  } catch (_) {
    return null;
  }

  return null;
}

String? _findVideoContentUrl(dynamic node) {
  if (node is Map) {
    final type = node['@type']?.toString().toLowerCase();
    if (type == 'videoobject') {
      final contentUrl = _normalizeTrailerUrl(node['contentUrl']?.toString());
      if (contentUrl != null) return contentUrl;
    }
    for (final value in node.values) {
      final found = _findVideoContentUrl(value);
      if (found != null) return found;
    }
  } else if (node is List) {
    for (final item in node) {
      final found = _findVideoContentUrl(item);
      if (found != null) return found;
    }
  }
  return null;
}

/// Parses the curated top hero carousel (`#cover-suggested-movies`) on the
/// f2mx.top homepage so newly hyped releases (like new series launches) appear
/// in the Home top row even before they accumulate IMDb ratings.
List<Media> parseHomeFeatured(String html) {
  if (html.trim().isEmpty) return const [];

  final document = html_parser.parse(html);
  var slides = document.querySelectorAll('#cover-suggested-movies .splide__slide');
  if (slides.isEmpty) {
    slides = document.querySelectorAll('#suggested-movies .splide__slide');
  }
  if (slides.isEmpty) return const [];

  final results = <Media>[];
  final seenUrls = <String>{};

  for (final slide in slides) {
    final linkEl =
        slide.querySelector('a.stretched-link') ?? slide.querySelector('a[href]');
    final rawHref = linkEl?.attributes['href']?.trim() ?? '';
    if (rawHref.isEmpty) continue;

    final url = rawHref.startsWith('http://') || rawHref.startsWith('https://')
        ? rawHref
        : '${AppConstants.baseurl}${rawHref.startsWith('/') ? rawHref : '/$rawHref'}';
    if (!seenUrls.add(url)) continue;

    final rawTitle = (slide.querySelector('h2')?.text ??
            linkEl?.text ??
            slide.querySelector('img')?.attributes['alt'] ??
            '')
        .trim();
    final title = decodeEntities(rawTitle).trim();
    if (title.isEmpty) continue;

    final img = slide.querySelector('.cover img') ?? slide.querySelector('img');
    final lazySrc = img?.attributes['data-splide-lazy']?.trim();
    final rawSrc = img?.attributes['src']?.trim();
    String? chosenImg;
    if (lazySrc != null && lazySrc.isNotEmpty) {
      chosenImg = resolveImage(decodeEntities(lazySrc));
    } else if (rawSrc != null &&
        rawSrc.isNotEmpty &&
        !rawSrc.startsWith('data:')) {
      chosenImg = resolveImage(decodeEntities(rawSrc));
    }
    if (chosenImg != null && chosenImg.isEmpty) chosenImg = null;

    final yearText = persianToLatinDigits(slide.querySelector('.year')?.text ?? '');
    final yearMatch = RegExp(r'\b(19|20)\d{2}\b').firstMatch(yearText);
    final year = yearMatch?.group(0);

    final rateRaw =
        persianToLatinDigits(slide.querySelector('.rate strong')?.text ?? '')
            .trim();
    final rating = (rateRaw.isNotEmpty && rateRaw != '0') ? rateRaw : null;

    final uri = Uri.tryParse(url);
    final path = uri?.path ?? url;
    final isSeries = path.contains('/series/');
    final idMatch = isSeries ? null : RegExp(r'^/(\d+)/').firstMatch(path);
    final postId = idMatch != null ? int.tryParse(idMatch.group(1)!) : null;

    results.add(
      Media(
        postId: postId,
        title: title,
        posterUrl: chosenImg,
        backdropUrl: chosenImg,
        year: year,
        rating: rating,
        url: url,
        type: isSeries ? 'series' : 'movie',
      ),
    );
  }

  return results;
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
