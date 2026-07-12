import 'package:dio/dio.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/media/media_detail.dart';
import '../../data/models/media/download_link.dart';
import '../../data/models/media/media.dart';
import '../../data/models/media/series_detail.dart';
import '../../data/models/media/movie_detail.dart';
import '../../data/models/media/cast.dart';
import '../../data/models/home/home_section.dart';

import '../exceptions/app_exception.dart';

import 'api_service.dart';

class ScraperService {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'User-Agent':
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
      },
    ),
  );

  final apiService = ApiService();

  Future<String> fetchHtml(String url) async {
    try {
      final response = await _dio.get(url);

      if (response.statusCode == 200) {
        return response.data.toString();
      } else if (response.statusCode == 404) {
        throw AppException(
          'محتوا یافت نشد',
          type: ExceptionType.notFound,
        );
      } else if (response.statusCode! >= 500) {
        throw AppException(
          'مشکل از سمت سرور',
          type: ExceptionType.server,
        );
      } else {
        throw AppException(
          'خطا در دریافت اطلاعات (${response.statusCode})',
          type: ExceptionType.server,
        );
      }
    } on DioException catch (e) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          throw AppException(
            'اتصال زمان‌بر شد. دوباره تلاش کنید.',
            type: ExceptionType.timeout,
            originalError: e,
          );

        case DioExceptionType.connectionError:
        case DioExceptionType.badCertificate:
          throw AppException(
            'اتصال اینترنت خود را بررسی کنید.',
            type: ExceptionType.network,
            originalError: e,
          );

        case DioExceptionType.badResponse:
          if (e.response?.statusCode == 404) {
            throw AppException('صفحه مورد نظر یافت نشد', type: ExceptionType.notFound);
          }
          throw AppException(
            'سرور در دسترس نیست',
            type: ExceptionType.server,
            originalError: e,
          );

        default:
          throw AppException(
            'خطایی رخ داده است',
            type: ExceptionType.unknown,
            originalError: e,
          );
      }
    } catch (e) {
      throw AppException(
        'خطایی رخ داده است',
        type: ExceptionType.unknown,
        originalError: e,
      );
    }
  }

  List<Media> parseFeatured(String html) {
    final document = parse(html);

    final cards = document.querySelectorAll(
      '#suggested-thumbnails .splide__slide',
    );

    final otherDetails = document.querySelectorAll(
        '#suggested-movies .splide__slide'
    );

    final featured = <Media>[];

    for (int i = 0; i < cards.length; i++) {
      final card = cards[i];
      final detail = otherDetails[i];

      String title =
          detail.querySelector('h2')?.text.trim() ?? '';

      String? yearOfTitle;

      final splits = title.split(' ');
      if (splits.length > 1 && int.tryParse(splits[splits.length-1]) != null) {
        title = splits.sublist(0, splits.length - 1).join(' ');
        yearOfTitle = splits[splits.length-1];
      }

      final spans = detail.querySelectorAll('span');

      final year =
      spans.isNotEmpty ? spans[0].text.trim() : yearOfTitle;

      featured.add(
        Media(
          title: title,
          posterUrl: card.querySelector('img')?.attributes['src'],
          url: detail.querySelector('a')?.attributes['href'] ?? '',
          year: year,
          rating: spans.length > 1 ? spans[1].querySelector('strong')?.text.trim() : null,
        ),
      );
    }

    return featured;
  }

  List<HomeSection> parseSections(String html) {
    final document = parse(html);

    final sections = <HomeSection>[];

    // Example selectors only
    final sectionElements = document.querySelectorAll('#siteBody section');

    for (final section in sectionElements) {
      final title =
          section.querySelector('p')?.text.trim() ?? 'Unknown';

      final mediaItems = <Media>[];

      final cards = section.querySelectorAll('article');

      for (final card in cards) {
        String title = card.querySelector('h2')?.text.trim() ?? '';
        String? yearOfTitle;

        final splits = title.split(' ');
        if (splits.length > 1 && int.tryParse(splits[splits.length-1]) != null) {
          title = splits.sublist(0, splits.length - 1).join(' ');
          yearOfTitle = splits[splits.length-1];
        }

        final yearText =
        card.querySelectorAll('.entry-meta span').last.text.trim();

        mediaItems.add(
          Media(
              title: title,
              posterUrl: card.querySelector('.wp-post-image')?.attributes['data-splide-lazy'],
              url: card.querySelector('.stretched-link')?.attributes['href'] ?? '',
              year: yearOfTitle ?? ((yearText.isNotEmpty) ? yearText : null),
              rating: card.querySelector('.entry-meta strong')?.text.trim(),
              subtitle: card.querySelector('.entry-icons i[title="زیرنویس چسبیده"]') != null,
              doubled: card.querySelector('.entry-icons i[title="دوبله فارسی"]') != null
          ),
        );
      }

      sections.add(
        HomeSection(
          title: title,
          items: mediaItems,
        ),
      );
    }

    return sections;
  }

  Future<MediaDetail> parseMediaDetails(String html, String url) async {
    final document = parse(html);

    String? title;
    String? poster;
    String? backdrop;
    String? rating;
    String? synopsis;
    String? releaseDate;
    int? runtime;
    String? country;
    String? status;
    String? type;

    bool subtitle = false;
    bool dubbed = false;

    List<String> genres = [];
    List<Cast> casts = [];
    List<DownloadLink> downloadLinks = [];

    backdrop = document.querySelector('.mb-coverimg')?.attributes['data-splide-lazy']
      ?? document.querySelector('.mb-coverimg')?.attributes['src'];

    final headerContainer = document.querySelector('.wrapper');

    if (headerContainer != null) {
      poster = headerContainer.querySelector('.wp-post-image')?.attributes['src'];

      final detailsContainer =
          headerContainer.querySelector('.position-relative');

      title = detailsContainer?.querySelector('h1')?.text.trim();

      final icons =
        detailsContainer?.querySelectorAll('.entry-icons .icon');

      subtitle = icons?.any(
            (e) => e.attributes['title']?.contains('زیرنویس') ?? false,
      ) ?? false;

      dubbed = icons?.any(
            (e) => e.attributes['title']?.contains('دوبله') ?? false,
      ) ?? false;

      rating = detailsContainer?.querySelector('.col-auto strong')
          ?.text
          .trim();

      synopsis = detailsContainer?.querySelector('.entry-excerpt')
          ?.text
          .trim();

      genres = detailsContainer?.querySelectorAll('.entry-genres a')
          .map((e) => e.text.trim())
          .toList() ?? [];

      for (final div in detailsContainer?.querySelectorAll('div') ?? []) {
        final text = div.text;

        if (text.contains('اکران')) {
          releaseDate = div.querySelector('span')?.text.trim();
        }

        if (text.contains('زمان')) {
          runtime = int.tryParse(
            RegExp(r'\d+').firstMatch(text)?.group(0) ?? '',
          );
        }

        if (text.contains('وضعیت')) {
          status = div.querySelector('span')?.text.trim();
        }

        if (text.contains('کشور')) {
          country = div.querySelector('a')?.text.trim();
        }
      }

      casts = detailsContainer?.querySelector('.persons-list')?.querySelectorAll('.person-item')
          .map((e) => Cast(
              name: e.querySelector('.person-name')?.text.trim() ?? '',
              role: e.querySelector('.person-role')?.text.trim() ?? '',
              imageUrl: RegExp(r'url\((.*?)\)').firstMatch(
                e.querySelector('.person-thumb')?.attributes['style'] ?? '',
              )?.group(1) ?? '',
            ),
          ).toList() ?? [];
    }

    final downloadSection = document.querySelector('#downloads');

    if (downloadSection != null) {
      type = (downloadSection.querySelectorAll('.download-season').isNotEmpty) ? 'series' : 'movie';
      if (type == 'series') {
        downloadLinks = _fetchSeriesDownloadLinks(downloadSection);
      } else {
        downloadLinks = _fetchMovieDownloadLinks(downloadSection);
      }
    }

    if (type == 'series') {
      final cleanedTitle = title?.replaceFirst(
        RegExp(r'\s*\(\d{4}\)$|\s+\d{4}$'),
        '',
      ).trim();
      final seasonsInfo = await apiService.getSeriesInfo(cleanedTitle ?? '');

      return SeriesDetail(
          title: title ?? '',
          posterUrl: poster,
          backdropUrl: backdrop,
          rating: rating,
          synopsis: synopsis,
          year: releaseDate,
          time: runtime,
          country: country,
          genres: genres,
          cast: casts,
          subtitle: subtitle,
          doubled: dubbed,
          downloadLinks: downloadLinks,
          url: url,
          seasons: seasonsInfo?[0],
          episodes: seasonsInfo?[1],
          status: status
      );
    } else {
      return MovieDetail(
        title: title ?? '',
        posterUrl: poster,
        backdropUrl: backdrop,
        rating: rating,
        synopsis: synopsis,
        year: releaseDate,
        time: runtime,
        country: country,
        genres: genres,
        cast: casts,
        subtitle: subtitle,
        doubled: dubbed,
        downloadLinks: downloadLinks,
        url: url,
      );
    }
  }

  List<DownloadLink> _fetchSeriesDownloadLinks(Element downloadSection) {
    final List<DownloadLink> links = [];

    final seasons =
      downloadSection.querySelectorAll('.download-season');

    for (final seasonElement in seasons) {
      final seasonButton = seasonElement.querySelector('button');

      final seasonText = seasonButton?.text ?? '';

      final seasonMatch = RegExp(r'فصل\s+(\S+)').firstMatch(seasonText);

      String season = 'فصل ${seasonMatch?.group(1) ?? ''}';

      // Convert Persian words to numbers
      if (seasonMatch != null) {
        final word = seasonMatch.group(1)!.trim();
        final number = _persianSeasonToNumber(word);

        if (number != null) {
          season = 'فصل $number';
        }
      }

      final type = seasonText.contains('دوبله')
          ? 'dubbed'
          : 'subtitle';

      final qualityBlocks =
        seasonElement.querySelectorAll('li');

      for (final qualityBlock in qualityBlocks) {
        final quality = qualityBlock
            .querySelector('span.text')
            ?.text
            .trim() ??
            'Unknown';

        final episodeLinks = qualityBlock.querySelectorAll(
          '.d-flex',
        );

        for (final episode in episodeLinks) {
          final anchors = episode.querySelectorAll('a');

          if (anchors.length < 3) continue;

          final url = anchors.last.attributes['href'];
          final kmLink = _extractUrl(anchors[anchors.length-2].attributes['onclick'] ?? '');

          final episodeText =
            anchors.last.text.trim();

          final episodeNumber = RegExp(r'\d+')
              .firstMatch(episodeText)
              ?.group(0);

          if (url != null) {
            links.add(
              DownloadLink(
                type: type,
                quality: quality,
                url: url,
                season: season,
                episode: episodeNumber,
                kmLink: kmLink
              ),
            );
          }
        }
      }
    }

    return links;
  }

  List<DownloadLink> _fetchMovieDownloadLinks(Element downloadSection) {
    final List<DownloadLink> links = [];

    final dubbedSections = downloadSection.querySelectorAll(
      '.dubbled li',
    );

    final subbedSections = downloadSection.querySelectorAll(
      '.hardsub li',
    );

    final sections = [dubbedSections, subbedSections];
    for (int i=0; i<2; i++) {
      final type = (i==0) ? 'dubbed' : 'subtitle';
      for (final li in sections[i]) {
        final quality =
          li.querySelector('.col-12')?.querySelector('.text')?.text.trim();

        final url = li.querySelector('a')?.attributes['href'];
        final kmLink = _extractUrl(li.querySelectorAll('a').last.attributes['onclick'] ?? '');
        debugPrint(kmLink);

        if (url != null) {
          links.add(
              DownloadLink(
                  type: type,
                  quality: quality ?? 'unknown',
                  url: url,
                  kmLink: kmLink
              )
          );
        }
      }
    }

    return links;
  }

  int? _persianSeasonToNumber(String text) {
    if (text.contains('اول')) return 1;
    if (text.contains('دوم')) return 2;
    if (text.contains('سوم')) return 3;
    if (text.contains('چهارم')) return 4;
    if (text.contains('پنجم')) return 5;
    if (text.contains('ششم')) return 6;
    if (text.contains('هفتم')) return 7;
    if (text.contains('هشتم')) return 8;
    if (text.contains('نهم')) return 9;
    if (text.contains('دهم')) return 10;

    return null; // No match, keep original text
  }

  String? _extractUrl(String input) {
    debugPrint(input);
    if (input.length <= 'handleDownloadClick('');return false;'.length)
      return null;

    String result = input.substring("handleDownloadClick('".length, input.length - "');return false;".length);
    if (result.endsWith("'")) result = result.substring(0, result.length-1);

    return result;
  }
}