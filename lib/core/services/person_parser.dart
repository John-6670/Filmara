import 'package:html/parser.dart' as html_parser;

import '../../data/models/media/media.dart';
import '../../data/models/media/person_detail.dart';
import '../constants/app_constants.dart';
import '../utils/utils.dart';

PersonDetail parsePersonPage(String html, String url) {
  final document = html_parser.parse(html);
  final head = document.querySelector('header.fmp-head');

  final rawName = head?.querySelector('h1.page-title')?.text.trim() ?? '';
  final name = decodeEntities(rawName);

  final rawEn = head?.querySelector('p.fmp-en')?.text.trim();
  final englishName =
      (rawEn != null && rawEn.isNotEmpty) ? decodeEntities(rawEn) : null;

  final rawPhoto = head?.querySelector('img.fmp-photo')?.attributes['src'];
  final resolvedPhoto =
      (rawPhoto != null && rawPhoto.trim().isNotEmpty)
          ? resolveImage(rawPhoto)
          : null;
  final photoUrl =
      (resolvedPhoto != null && resolvedPhoto.isNotEmpty)
          ? resolvedPhoto
          : null;

  final facts = <String>[];
  if (head != null) {
    for (final factEl in head.querySelectorAll('p.fmp-facts')) {
      final text = decodeEntities(factEl.text)
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (text.isNotEmpty) facts.add(text);
    }
  }

  final rawBio = head?.querySelector('details.fmp-bio div')?.text;
  final bio = (rawBio != null && rawBio.trim().isNotEmpty)
      ? decodeEntities(rawBio).replaceAll(RegExp(r'\s+'), ' ').trim()
      : null;

  final credits = <PersonCredit>[];
  final seenUrls = <String>{};

  for (final itemEl in document.querySelectorAll('div.fmp-item')) {
    final linkEl = itemEl.querySelector('a.stretched-link');
    final rawHref = linkEl?.attributes['href']?.trim() ?? '';
    if (rawHref.isEmpty) continue;

    final fullUrl = rawHref.startsWith('http://') ||
            rawHref.startsWith('https://')
        ? rawHref
        : '${AppConstants.baseurl}${rawHref.startsWith('/') ? rawHref : '/$rawHref'}';

    if (!seenUrls.add(fullUrl)) continue;

    final isSeries = fullUrl.contains('/series/');
    final type = isSeries ? 'series' : 'movie';

    int? postId;
    if (!isSeries) {
      final uri = Uri.tryParse(fullUrl);
      final path = uri?.path ?? fullUrl;
      final idMatch = RegExp(r'^/(\d+)/').firstMatch(path);
      if (idMatch != null) postId = int.tryParse(idMatch.group(1)!);
    }

    final rawTitle = itemEl.querySelector('h2.entry-title')?.text.trim() ?? '';
    final title = decodeEntities(rawTitle);
    if (title.isEmpty) continue;

    final rawPoster =
        itemEl.querySelector('figure.entry-cover img')?.attributes['src'];
    final resolvedPoster =
        (rawPoster != null && rawPoster.trim().isNotEmpty)
            ? resolveImage(rawPoster)
            : null;
    final posterUrl =
        (resolvedPoster != null && resolvedPoster.isNotEmpty)
            ? resolvedPoster
            : null;

    final metaEl = itemEl.querySelector('.entry-meta');
    final rawRating = metaEl?.querySelector('strong')?.text.trim();
    final rating = (rawRating != null && rawRating.isNotEmpty)
        ? persianToLatinDigits(rawRating)
        : null;

    String? year;
    final metaText = persianToLatinDigits(metaEl?.text ?? '');
    final yearMatch = RegExp(r'\b(19|20)\d{2}\b').firstMatch(metaText);
    if (yearMatch != null) {
      year = yearMatch.group(0);
    }

    bool? doubled;
    bool? subtitle;
    for (final iconEl in itemEl.querySelectorAll('.entry-icons i')) {
      final titleAttr = iconEl.attributes['title'] ?? '';
      if (titleAttr.contains('دوبله')) doubled = true;
      if (titleAttr.contains('زیرنویس')) subtitle = true;
    }

    final genres = itemEl
        .querySelectorAll('.entry-ganers a')
        .map((a) => decodeEntities(a.text).trim())
        .where((g) => g.isNotEmpty)
        .toList();

    final rawRole = itemEl.querySelector('p.fmp-did')?.text.trim();
    final role =
        (rawRole != null && rawRole.isNotEmpty) ? decodeEntities(rawRole) : null;

    credits.add(
      PersonCredit(
        media: Media(
          postId: postId,
          title: title,
          posterUrl: posterUrl,
          year: year,
          rating: rating,
          genres: genres,
          subtitle: subtitle,
          doubled: doubled,
          url: fullUrl,
          type: type,
        ),
        role: role,
      ),
    );
  }

  return PersonDetail(
    name: name.isNotEmpty ? name : (englishName ?? ''),
    englishName: englishName,
    url: url,
    photoUrl: photoUrl,
    facts: facts,
    bio: bio,
    credits: credits,
  );
}
